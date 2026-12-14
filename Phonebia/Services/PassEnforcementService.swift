import AVFoundation
import Foundation
import Observation

public enum ExpiryEnforcementAction: Equatable, Sendable {
    case triggerAlarm
    case deferForCall
    case skipDisabled
    case skipUserExitedApp
    case skipNotRestricted
}

/// Keeps a lightweight `.mixWithOthers` background audio session alive while an emergency
/// pass is active so Phonebia can immediately interrupt media and fire the expiry alarm
/// the exact second the pass runs out (even while the user is inside the target app).
@MainActor
@Observable
public final class PassEnforcementService {
    public static let shared = PassEnforcementService()

    public private(set) var isArmed: Bool = false
    public private(set) var armedAppName: String?
    public private(set) var armedExpiresAt: Date?

    private var keepAlivePlayer: AVAudioPlayer?
    private var expiryTimer: Timer?
    private var deferredCallTimer: Timer?
    private var monitoredPass: EmergencyPass?
    private var interruptionObserver: NSObjectProtocol?
    private var keepAliveWAVCache: Data?

    private init() {
        observeAudioInterruptions()
    }

    // MARK: - Pure Testable Decision Logic

    public static func evaluateExpiryAction(
        pass: EmergencyPass,
        isStillRestrictedAfterExpiry: Bool,
        strictAlarmEnabled: Bool,
        allowAccessDuringCalls: Bool,
        isCallActive: Bool,
        appClosedAt: Date?
    ) -> ExpiryEnforcementAction {
        guard strictAlarmEnabled else {
            return .skipDisabled
        }
        if let appClosedAt, appClosedAt >= pass.issuedAt {
            return .skipUserExitedApp
        }
        guard isStillRestrictedAfterExpiry else {
            return .skipNotRestricted
        }
        if allowAccessDuringCalls && isCallActive {
            return .deferForCall
        }
        return .triggerAlarm
    }

    // MARK: - Public Controls

    public func armEnforcement(for pass: EmergencyPass) {
        let store = PhonebiaStore.shared
        guard store.state.emergencyConfig.strictPassExpiryAlarm else { return }
        guard pass.expiresAt > Date() else { return }

        clearClosedTimestamp(for: pass.appID)
        disarm(deactivateAudio: false)

        monitoredPass = pass
        isArmed = true
        armedAppName = pass.appName
        armedExpiresAt = pass.expiresAt

        startKeepAliveAudio()
        startExpiryCountdownTimer(for: pass)
    }

    public func disarm(forAppID appID: UUID? = nil, deactivateAudio: Bool = true) {
        if let appID, let current = monitoredPass, current.appID != appID {
            return
        }

        expiryTimer?.invalidate()
        expiryTimer = nil

        deferredCallTimer?.invalidate()
        deferredCallTimer = nil

        keepAlivePlayer?.stop()
        keepAlivePlayer = nil

        monitoredPass = nil
        isArmed = false
        armedAppName = nil
        armedExpiresAt = nil

        if deactivateAudio && !AlarmAudioEngine.shared.isPlaying {
            try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }

    public func markAppOpened(appID: UUID, at date: Date = Date()) {
        clearClosedTimestamp(for: appID)
    }

    public func markAppClosed(appID: UUID, at date: Date = Date()) {
        AppGroupContainer.sharedUserDefaults().set(date.timeIntervalSince1970, forKey: closedTimestampKey(for: appID))
        disarm(forAppID: appID, deactivateAudio: true)
        NotificationService.shared.cancelEmergencyPassNotifications(for: appID)
    }

    public func syncActivePasses(now: Date = Date()) {
        let store = PhonebiaStore.shared
        guard store.state.emergencyConfig.strictPassExpiryAlarm else {
            if isArmed {
                disarm(deactivateAudio: true)
            }
            return
        }

        let validPasses = store.state.activePasses
            .filter { pass in
                guard pass.expiresAt > now else { return false }
                if let closedAt = lastClosedAt(for: pass.appID), closedAt >= pass.issuedAt {
                    return false
                }
                return true
            }
            .sorted { $0.expiresAt < $1.expiresAt }

        guard let nextPass = validPasses.first else {
            if isArmed {
                disarm(deactivateAudio: true)
            }
            return
        }

        if monitoredPass?.id != nextPass.id {
            armEnforcement(for: nextPass)
        }
    }

    // MARK: - Internals

    private func closedTimestampKey(for appID: UUID) -> String {
        "phonebia.lastClosedAt.\(appID.uuidString)"
    }

    private func lastClosedAt(for appID: UUID) -> Date? {
        let raw = AppGroupContainer.sharedUserDefaults().double(forKey: closedTimestampKey(for: appID))
        guard raw > 0 else { return nil }
        return Date(timeIntervalSince1970: raw)
    }

    private func clearClosedTimestamp(for appID: UUID) {
        AppGroupContainer.sharedUserDefaults().removeObject(forKey: closedTimestampKey(for: appID))
    }

    private func startKeepAliveAudio() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Non-fatal in simulator or restricted environments
        }

        let wavData = keepAliveWAVCache ?? {
            let generated = AlarmWaveSynthesizer.makeKeepAliveWAVData()
            keepAliveWAVCache = generated
            return generated
        }()

        do {
            let player = try AVAudioPlayer(data: wavData)
            player.numberOfLoops = -1
            player.volume = 0.02
            player.prepareToPlay()
            player.play()
            keepAlivePlayer = player
        } catch {
            keepAlivePlayer = nil
        }
    }

    private func startExpiryCountdownTimer(for pass: EmergencyPass) {
        expiryTimer?.invalidate()
        expiryTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isArmed, self.monitoredPass?.id == pass.id else { return }
                if Date() >= pass.expiresAt {
                    self.handlePassExpired(pass: pass)
                }
            }
        }
    }

    private func handlePassExpired(pass: EmergencyPass) {
        expiryTimer?.invalidate()
        expiryTimer = nil

        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        let now = Date()
        store.pruneExpiredSessions(now: now, saveIfChanged: true)

        let isStillRestricted = RuleEngine.evaluate(
            appID: pass.appID,
            in: store.state,
            at: now,
            isCallActive: false
        ).isBlocked

        let action = Self.evaluateExpiryAction(
            pass: pass,
            isStillRestrictedAfterExpiry: isStillRestricted,
            strictAlarmEnabled: store.state.emergencyConfig.strictPassExpiryAlarm,
            allowAccessDuringCalls: store.state.allowAccessDuringCalls,
            isCallActive: CallStateMonitor.shared.isCallActiveSync(),
            appClosedAt: lastClosedAt(for: pass.appID)
        )

        switch action {
        case .triggerAlarm:
            disarm(forAppID: pass.appID, deactivateAudio: false)
            NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
            let app = store.findApp(id: pass.appID) ?? MonitoredApp(id: pass.appID, name: pass.appName)
            AlarmCoordinator.shared.triggerPassExpiryBreach(app: app)

        case .deferForCall:
            startDeferredCallCheck(for: pass)

        case .skipDisabled, .skipUserExitedApp, .skipNotRestricted:
            disarm(forAppID: pass.appID, deactivateAudio: true)
        }
    }

    private func startDeferredCallCheck(for pass: EmergencyPass) {
        deferredCallTimer?.invalidate()
        let deadline = pass.expiresAt.addingTimeInterval(30 * 60)
        deferredCallTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isArmed, self.monitoredPass?.id == pass.id else { return }
                let now = Date()
                if now >= deadline {
                    self.disarm(forAppID: pass.appID, deactivateAudio: true)
                    return
                }
                if !CallStateMonitor.shared.isCallActiveSync() {
                    self.deferredCallTimer?.invalidate()
                    self.deferredCallTimer = nil
                    self.handlePassExpired(pass: pass)
                }
            }
        }
    }

    private func observeAudioInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let userInfo = notification.userInfo,
                  let typeVal = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else {
                return
            }
            Task { @MainActor [weak self] in
                guard let self,
                      self.isArmed,
                      self.monitoredPass != nil,
                      !AlarmAudioEngine.shared.isPlaying else {
                    return
                }
                if type == .ended {
                    let session = AVAudioSession.sharedInstance()
                    try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
                    try? session.setActive(true)
                    self.keepAlivePlayer?.play()
                }
            }
        }
    }
}
