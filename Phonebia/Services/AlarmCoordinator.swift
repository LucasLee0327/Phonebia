import Foundation
import Observation

public struct ActiveBreachSession: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let eventID: UUID?
    public let app: MonitoredApp
    public let ruleTitle: String
    public let warningHeadline: String
    public let warningBadge: String
    public let startedAt: Date
    public let isTestPreview: Bool
    public let graceWindowSeconds: Double
    public let selectedMediaID: UUID?

    public init(
        id: UUID,
        eventID: UUID?,
        app: MonitoredApp,
        ruleTitle: String,
        warningHeadline: String,
        warningBadge: String,
        startedAt: Date,
        isTestPreview: Bool,
        graceWindowSeconds: Double,
        selectedMediaID: UUID? = nil
    ) {
        self.id = id
        self.eventID = eventID
        self.app = app
        self.ruleTitle = ruleTitle
        self.warningHeadline = warningHeadline
        self.warningBadge = warningBadge
        self.startedAt = startedAt
        self.isTestPreview = isTestPreview
        self.graceWindowSeconds = graceWindowSeconds
        self.selectedMediaID = selectedMediaID
    }
}

public struct BreachAftermath: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let app: MonitoredApp
    public let todayBlockedCount: Int
    public let exposureSeconds: Int
}

@MainActor
@Observable
public final class AlarmCoordinator {
    public static let shared = AlarmCoordinator()

    public var activeBreach: ActiveBreachSession?
    public var aftermathSummary: BreachAftermath?
    public private(set) var graceRemainingSeconds: Double = 0.0
    public private(set) var isAlarmSounding: Bool = false

    private var graceTimer: Timer?
    private var lastPickedHeadline: String?
    private var lastPickedMediaID: UUID?

    private init() {
        CallStateMonitor.shared.setOnActiveCallDetected {
            Task { @MainActor in
                let store = PhonebiaStore.shared
                let coordinator = AlarmCoordinator.shared
                guard store.state.allowAccessDuringCalls,
                      let breach = coordinator.activeBreach,
                      !breach.isTestPreview else {
                    return
                }
                coordinator.dismissActiveBreach(outcome: .bypassedForCall)
            }
        }
    }

    public func triggerBreach(app: MonitoredApp, ruleTitle: String) {
        let store = PhonebiaStore.shared
        if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
            return
        }
        let settings = store.state.alarmSettings

        if activeBreach != nil {
            stopHardwareOutputsOnly()
        }

        let copy = settings.pickWarningCopy(avoiding: lastPickedHeadline)
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let eventID = store.recordBreachStart(app: app, ruleTitle: ruleTitle)
        let session = ActiveBreachSession(
            id: UUID(),
            eventID: eventID,
            app: app,
            ruleTitle: ruleTitle,
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: Date(),
            isTestPreview: false,
            graceWindowSeconds: settings.graceWindowSeconds,
            selectedMediaID: pickedMedia?.id
        )
        beginSession(session, settings: settings)
    }

    public func triggerPassExpiryBreach(app: MonitoredApp, ruleTitle: String = "通行證時間已到") {
        let store = PhonebiaStore.shared
        if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
            return
        }
        let settings = store.state.alarmSettings

        if activeBreach != nil {
            stopHardwareOutputsOnly(deactivateAudioSession: false)
        }

        let copy = settings.pickWarningCopy(avoiding: lastPickedHeadline)
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let eventID = store.recordBreachStart(app: app, ruleTitle: ruleTitle)
        let session = ActiveBreachSession(
            id: UUID(),
            eventID: eventID,
            app: app,
            ruleTitle: ruleTitle,
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: Date(),
            isTestPreview: false,
            graceWindowSeconds: 0.0,
            selectedMediaID: pickedMedia?.id
        )
        beginSession(session, settings: settings, interruptOtherAudio: true)
        NotificationService.shared.schedulePassExpiryAlarmActiveNotification(appName: app.name)
    }

    public func triggerTestAlarm(customSettings: AlarmSettings? = nil) {
        let store = PhonebiaStore.shared
        let settings = customSettings ?? store.state.alarmSettings
        let sampleApp = store.state.monitoredApps.first
            ?? MonitoredAppPreset.catalog[0].toMonitoredApp()

        let copy = settings.pickWarningCopy(avoiding: lastPickedHeadline)
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let session = ActiveBreachSession(
            id: UUID(),
            eventID: nil,
            app: sampleApp,
            ruleTitle: "模擬測試警報",
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: Date(),
            isTestPreview: true,
            graceWindowSeconds: settings.graceWindowSeconds,
            selectedMediaID: pickedMedia?.id
        )
        beginSession(session, settings: settings)
    }

    public func triggerPassExpiryBreach(app: MonitoredApp, ruleTitle: String = "通行證時間已到") {
        let store = PhonebiaStore.shared
        if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
            return
        }
        let settings = store.state.alarmSettings

        if activeBreach != nil {
            stopHardwareOutputsOnly(deactivateAudioSession: false)
        }

        let copy = settings.pickWarningCopy(avoiding: lastPickedHeadline)
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let eventID = store.recordBreachStart(app: app, ruleTitle: ruleTitle)
        let session = ActiveBreachSession(
            id: UUID(),
            eventID: eventID,
            app: app,
            ruleTitle: ruleTitle,
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: Date(),
            isTestPreview: false,
            graceWindowSeconds: 0.0,
            selectedMediaID: pickedMedia?.id
        )
        beginSession(session, settings: settings, interruptOtherAudio: true)
        NotificationService.shared.schedulePassExpiryAlarmActiveNotification(appName: app.name)
    }

    public func dismissActiveBreach(outcome: BreachOutcome = .dismissed) {
        guard let session = activeBreach else { return }
        stopHardwareOutputsOnly()
        activeBreach = nil
        NotificationService.shared.cancelPassExpiryAlarmActiveNotifications()

        let now = Date()
        let exposure = max(0, Int(now.timeIntervalSince(session.startedAt)))

        if let eventID = session.eventID {
            let store = PhonebiaStore.shared
            store.finalizeBreach(id: eventID, outcome: outcome, dismissedAt: now)
            if outcome == .dismissed {
                let blockedCount = RuleEngine.todayBlockedCount(in: store.state, at: now)
                aftermathSummary = BreachAftermath(
                    id: UUID(),
                    app: session.app,
                    todayBlockedCount: blockedCount,
                    exposureSeconds: exposure
                )
            }
        }
    }

    public func clearAftermath() {
        aftermathSummary = nil
    }

    public func handleSceneDidEnterBackground() {
        PhonebiaStore.shared.relockSettings()
        guard let session = activeBreach, !session.isTestPreview else { return }
        NotificationService.shared.scheduleBackgroundEscapeReminder(appName: session.app.name)
    }

    // MARK: - Internals

    private func beginSession(_ session: ActiveBreachSession, settings: AlarmSettings, interruptOtherAudio: Bool = false) {
        graceTimer?.invalidate()
        graceTimer = nil
        aftermathSummary = nil
        activeBreach = session

        if settings.hapticsEnabled {
            HapticAlarmEngine.shared.startAlarmHaptics(profile: settings.soundProfile)
        }

        if session.graceWindowSeconds > 0.1 {
            isAlarmSounding = false
            graceRemainingSeconds = session.graceWindowSeconds
            let startTime = Date()
            graceTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] timer in
                Task { @MainActor [weak self] in
                    guard let self, let current = self.activeBreach, current.id == session.id else {
                        timer.invalidate()
                        return
                    }
                    let elapsed = Date().timeIntervalSince(startTime)
                    let remaining = max(0.0, session.graceWindowSeconds - elapsed)
                    self.graceRemainingSeconds = remaining
                    if remaining <= 0.0 {
                        timer.invalidate()
                        self.graceTimer = nil
                        self.startAudioNow(settings: settings, appName: session.app.name, interruptOtherAudio: interruptOtherAudio)
                    }
                }
            }
        } else {
            graceRemainingSeconds = 0
            startAudioNow(settings: settings, appName: session.app.name, interruptOtherAudio: interruptOtherAudio)
        }
    }

    private func startAudioNow(settings: AlarmSettings, appName: String, interruptOtherAudio: Bool = false) {
        guard activeBreach != nil else { return }
        isAlarmSounding = true
        AlarmAudioEngine.shared.startAlarm(settings: settings, appName: appName, interruptOtherAudio: interruptOtherAudio)
    }

    private func stopHardwareOutputsOnly(deactivateAudioSession: Bool = true) {
        graceTimer?.invalidate()
        graceTimer = nil
        graceRemainingSeconds = 0
        isAlarmSounding = false
        AlarmAudioEngine.shared.stop(restoreVolume: true, deactivateSession: deactivateAudioSession)
        HapticAlarmEngine.shared.stop()
    }
}
