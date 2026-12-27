import CryptoKit
import Foundation
import Observation

@MainActor
@Observable
public final class PhonebiaStore {
    public static let shared = PhonebiaStore()

    public private(set) var state: PhonebiaState
    public private(set) var lastPersistError: String?
    public private(set) var isSettingsUnlocked: Bool = false
    public var statusBannerMessage: String?

    public var requiresPasscodeForSettings: Bool {
        state.settingsLockEnabled && state.settingsPasscodeHash != nil && !isSettingsUnlocked
    }

    public enum ShortcutHealthStatus: Equatable, Sendable {
        case unconfigured
        case healthy
        case staleNeedsCheck(daysSinceLastHeartbeat: Int)
    }

    public var hasAnyShortcutSetup: Bool {
        state.universalShortcutConfigured || state.monitoredApps.contains {
            $0.shortcutConfigured || $0.lastInterceptedAt != nil
        }
    }

    public var hasVerifiedAppCloseAutomation: Bool {
        state.lastAppClosedSignalAt != nil
    }

    public func recordAppClosedAutomationSignal(at date: Date = Date()) {
        state.lastAppClosedSignalAt = date
        save()
    }

    /// Returns `.staleNeedsCheck` ONLY when shortcuts were previously configured, at least one monitored
    /// app is actively enabled, and we have a recorded heartbeat baseline older than 72 hours.
    public func shortcutHealthStatus(now: Date = Date()) -> ShortcutHealthStatus {
        guard hasAnyShortcutSetup else { return .unconfigured }
        let hasActiveTargets = state.monitoredApps.contains(where: \.isEnabled)
        guard hasActiveTargets else { return .healthy }
        guard let lastHeartbeat = state.lastShortcutHeartbeatAt else { return .healthy }

        let elapsed = now.timeIntervalSince(lastHeartbeat)
        if elapsed >= 3 * 24 * 3600 {
            let days = max(3, Int(elapsed / 86_400))
            return .staleNeedsCheck(daysSinceLastHeartbeat: days)
        }
        return .healthy
    }

    private let fileURL: URL

    /// Why the file on disk must not be overwritten yet. `nil` means writes are allowed.
    private enum WriteBlock {
        /// Exists but was never loaded; blocked until `reloadFromDisk` succeeds.
        case unreadable
        /// Must be backed up before the next write.
        case undecodable
    }

    private enum LoadResult {
        case loaded(PhonebiaState)
        case missing
        case unreadable
        case undecodable
    }

    @ObservationIgnored private var writeBlock: WriteBlock?

    public init(fileURL: URL? = nil) {
        let resolvedURL = fileURL ?? Self.defaultStateURL()
        self.fileURL = resolvedURL
        let initial = Self.loadOrSeed(from: resolvedURL)
        self.state = initial.state
        self.writeBlock = initial.writeBlock
        if initial.writeBlock == .undecodable {
            save()
        }
        pruneExpiredSessions()
    }

    // MARK: - Persistence

    public static func defaultStateURL() -> URL {
        AppGroupContainer.stateFileURL()
    }

    private static func readDataCoordinated(from url: URL) throws -> Data {
        var result: Result<Data, Error>?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(readingItemAt: url, options: [], error: nil) { coordinatedURL in
            result = Result { try Data(contentsOf: coordinatedURL) }
        }
        if let result {
            return try result.get()
        }
        return try Data(contentsOf: url)
    }

    private static func writeDataCoordinated(_ data: Data, to url: URL) throws {
        var coordinatorError: NSError?
        var writeError: Error?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(writingItemAt: url, options: [.forReplacing], error: &coordinatorError) { coordinatedURL in
            do {
                try data.write(to: coordinatedURL, options: [.atomic])
            } catch {
                writeError = error
            }
        }
        if let writeError {
            throw writeError
        }
        if let coordinatorError {
            throw coordinatorError
        }
    }

    private static func load(from url: URL) -> LoadResult {
        let data: Data
        do {
            data = try readDataCoordinated(from: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return .missing
        } catch {
            return .unreadable
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode(PhonebiaState.self, from: data) else {
            return .undecodable
        }
        return .loaded(decoded)
    }

    private static func loadOrSeed(from url: URL) -> (state: PhonebiaState, writeBlock: WriteBlock?) {
        switch load(from: url) {
        case .loaded(var decoded):
            if decoded.schemaVersion < 3 {
                decoded.schemaVersion = 3
                persist(state: decoded, to: url)
            }
            return (decoded, nil)
        case .missing:
            let seeded = PhonebiaState.seededDefault()
            persist(state: seeded, to: url)
            return (seeded, nil)
        case .unreadable:
            return (PhonebiaState.seededDefault(), .unreadable)
        case .undecodable:
            return (PhonebiaState.seededDefault(), .undecodable)
        }
    }

    /// Copies the original bytes to a uniquely named sibling file.
    private static func backUpStateFile(at url: URL) -> Bool {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withYear, .withMonth, .withDay, .withTime, .withTimeZone]
        let stamp = formatter.string(from: Date())
        let baseName = url.deletingPathExtension().lastPathComponent
        let backupURL = url.deletingLastPathComponent()
            .appendingPathComponent("\(baseName).corrupt-\(stamp)-\(UUID().uuidString).json")
        do {
            try readDataCoordinated(from: url).write(to: backupURL, options: [.atomic])
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    private static func persist(state: PhonebiaState, to url: URL) -> Error? {
        do {
            let dir = url.deletingLastPathComponent()
            if !FileManager.default.fileExists(atPath: dir.path) {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(state)
            try writeDataCoordinated(data, to: url)
            return nil
        } catch {
            return error
        }
    }

    /// Never writes to disk. On failure the in-memory state is kept.
    public func reloadFromDisk() {
        switch Self.load(from: fileURL) {
        case .loaded(var decoded):
            if decoded.schemaVersion < 3 {
                decoded.schemaVersion = 3
            }
            writeBlock = nil
            self.state = decoded
            pruneExpiredSessions(saveIfChanged: false)
        case .missing:
            writeBlock = nil
        case .unreadable:
            // Keep `writeBlock` as is: if the file was loaded earlier, memory is still current.
            break
        case .undecodable:
            writeBlock = .undecodable
        }
    }

    private func save() {
        if writeBlock == .undecodable, Self.backUpStateFile(at: fileURL) {
            writeBlock = nil
        }
        guard writeBlock == nil else {
            // Skip the widget snapshot too: memory may only hold defaults here.
            lastPersistError = "原有紀錄暫時無法讀取或備份，已暫停寫入以免覆蓋"
            return
        }
        if let err = Self.persist(state: state, to: fileURL) {
            lastPersistError = err.localizedDescription
        } else {
            lastPersistError = nil
        }
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            syncWidgetSnapshot()
        }
    }

    public func syncWidgetSnapshot(now: Date = Date()) {
        let snap = buildWidgetSnapshot(now: now)
        WidgetSharedSnapshot.save(snap)
    }

    public func buildWidgetSnapshot(now: Date = Date()) -> WidgetSharedSnapshot {
        let activeFocus = state.activeFocusSession.flatMap { $0.targetEndAt > now ? $0 : nil }
        let activePass = state.activePasses.first { $0.isActive(at: now) }
        return WidgetSharedSnapshot(
            updatedAt: now,
            todayFocusMinutes: RuleEngine.todayFocusMinutes(in: state, at: now),
            todayFocusSessions: RuleEngine.todayFocusSessionCount(in: state, at: now),
            todayBlockedCount: RuleEngine.todayBlockedCount(in: state, at: now),
            todaySoberPercent: Int(round(RuleEngine.todaySoberRatio(in: state, at: now) * 100)),
            enabledAppCount: state.monitoredApps.filter(\.isEnabled).count,
            hasShortcutSetup: hasAnyShortcutSetup,
            activeFilmingTitle: activeFocus?.title,
            activeFilmingStart: activeFocus?.startedAt,
            activeFilmingEnd: activeFocus?.targetEndAt,
            activePassAppName: activePass?.appName,
            activePassEnd: activePass?.expiresAt,
            hourlyFocusMinutes: FilmStripCalculator.hourlyFocusMinutes(in: state, on: now)
        )
    }

    public func pruneExpiredSessions(now: Date = Date(), saveIfChanged: Bool = true) {
        var changed = false
        let filteredPasses = state.activePasses.filter { $0.isActive(at: now) }
        if filteredPasses.count != state.activePasses.count {
            state.activePasses = filteredPasses
            changed = true
        }
        if let ql = state.quickLock, ql.endsAt <= now {
            state.quickLock = nil
            changed = true
        }
        if let silentUntil = state.meetingSilentUntil, silentUntil <= now {
            state.meetingSilentUntil = nil
            changed = true
        }
        if let focus = state.activeFocusSession, focus.targetEndAt <= now {
            let reel = CompletedFocusReel(
                title: focus.title,
                startedAt: focus.startedAt,
                endedAt: focus.targetEndAt,
                durationMinutes: focus.durationMinutes,
                completedNormally: true
            )
            state.completedFocusReels.insert(reel, at: 0)
            if state.completedFocusReels.count > 500 {
                state.completedFocusReels = Array(state.completedFocusReels.prefix(500))
            }
            state.activeFocusSession = nil
            LiveActivityManager.shared.endAllFilmingActivities()
            AlarmKitScheduler.shared.cancelFilmingCompletion()
            changed = true
        }
        let decayed = EscalationEngine.applyingDecay(to: state.escalationState, at: now)
        if decayed != state.escalationState {
            state.escalationState = decayed
            changed = true
        }
        if state.isTonightPosterSeizedNG,
           let seizedAt = state.tonightPosterSeizedAt,
           !Calendar.current.isDate(seizedAt, inSameDayAs: now) {
            state.isTonightPosterSeizedNG = false
            state.tonightPosterSeizedAt = nil
            changed = true
        }
        if changed && saveIfChanged {
            save()
        }
    }

    // MARK: - Monitored Apps CRUD

    public func addMonitoredApp(_ app: MonitoredApp) {
        guard !state.monitoredApps.contains(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                == app.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }) else {
            return
        }
        state.monitoredApps.append(app)
        save()
    }

    public func updateMonitoredApp(_ app: MonitoredApp) {
        guard let idx = state.monitoredApps.firstIndex(where: { $0.id == app.id }) else { return }
        state.monitoredApps[idx] = app
        save()
    }

    public func toggleAppEnabled(id: UUID) {
        guard let idx = state.monitoredApps.firstIndex(where: { $0.id == id }) else { return }
        state.monitoredApps[idx].isEnabled.toggle()
        save()
    }

    public func markShortcutConfigured(id: UUID, configured: Bool) {
        guard let idx = state.monitoredApps.firstIndex(where: { $0.id == id }) else { return }
        state.monitoredApps[idx].shortcutConfigured = configured
        save()
    }

    public func deleteMonitoredApp(id: UUID) {
        state.monitoredApps.removeAll { $0.id == id }
        state.activePasses.removeAll { $0.appID == id }
        for idx in state.schedules.indices {
            state.schedules[idx].assignedAppIDs.remove(id)
        }
        save()
    }

    public func findApp(id: UUID?) -> MonitoredApp? {
        guard let id else { return state.monitoredApps.first }
        return state.monitoredApps.first { $0.id == id }
    }

    public func findApp(named name: String) -> MonitoredApp? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let norm = trimmed.lowercased()
        if let exact = state.monitoredApps.first(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == norm
        }) {
            return exact
        }
        return state.monitoredApps.first {
            MonitoredAppPreset.fuzzyMatchName(trimmed, against: $0)
        }
    }

    public func setUniversalShortcutConfigured(_ configured: Bool) {
        state.universalShortcutConfigured = configured
        save()
    }

    public func setAutoRegisterDetectedApps(_ enabled: Bool) {
        state.autoRegisterDetectedApps = enabled
        save()
    }

    public func setAllowAccessDuringCalls(_ enabled: Bool) {
        state.allowAccessDuringCalls = enabled
        save()
    }

    @discardableResult
    public func recordShortcutHeartbeat(
        appName: String,
        autoRegisterIfMissing: Bool = true,
        at date: Date = Date()
    ) -> MonitoredApp? {
        let trimmed = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        state.universalShortcutConfigured = true
        state.lastDetectedAppName = trimmed
        state.lastShortcutHeartbeatAt = date

        if let existing = findApp(named: trimmed),
           let idx = state.monitoredApps.firstIndex(where: { $0.id == existing.id }) {
            state.monitoredApps[idx].shortcutConfigured = true
            state.monitoredApps[idx].lastInterceptedAt = date
            save()
            return state.monitoredApps[idx]
        }

        guard autoRegisterIfMissing && state.autoRegisterDetectedApps else {
            save()
            return nil
        }

        let created: MonitoredApp
        if let preset = MonitoredAppPreset.matchPreset(forName: trimmed) {
            created = MonitoredApp(
                name: preset.name,
                urlScheme: preset.urlScheme,
                symbolName: preset.symbolName,
                accentHex: preset.accentHex,
                isEnabled: true,
                strictness: .standard,
                shortcutConfigured: true,
                lastInterceptedAt: date,
                createdAt: date
            )
        } else {
            created = MonitoredApp(
                name: trimmed,
                urlScheme: "",
                symbolName: "app.badge.fill",
                accentHex: "#FF3B1D",
                isEnabled: true,
                strictness: .standard,
                shortcutConfigured: true,
                lastInterceptedAt: date,
                createdAt: date
            )
        }
        state.monitoredApps.append(created)
        save()
        return created
    }

    // MARK: - Blocked Websites CRUD (Safari Extension Sync)

    public func addBlockedWebsite(_ site: BlockedWebsite) {
        let normalized = BlockedWebsite.normalizeDomain(site.domain)
        guard !normalized.isEmpty else { return }
        guard !state.blockedWebsites.contains(where: {
            BlockedWebsite.normalizeDomain($0.domain) == normalized
        }) else {
            return
        }
        var copy = site
        copy.domain = normalized
        state.blockedWebsites.append(copy)
        save()
    }

    public func toggleWebsiteEnabled(id: UUID) {
        guard let idx = state.blockedWebsites.firstIndex(where: { $0.id == id }) else { return }
        state.blockedWebsites[idx].isEnabled.toggle()
        save()
    }

    public func toggleWebsiteAlwaysBlock(id: UUID) {
        guard let idx = state.blockedWebsites.firstIndex(where: { $0.id == id }) else { return }
        state.blockedWebsites[idx].alwaysBlock.toggle()
        save()
    }

    public func deleteBlockedWebsite(id: UUID) {
        state.blockedWebsites.removeAll { $0.id == id }
        save()
    }

    public func setSafariAutoTriggerAlarm(_ enabled: Bool) {
        state.safariAutoTriggerAlarm = enabled
        save()
    }

    public func markSafariSyncedNow(at date: Date = Date()) {
        state.lastSafariSyncedAt = date
        statusBannerMessage = "Safari 網站封鎖規則已同步完成"
        save()
    }

    // MARK: - Schedules CRUD (Respects Lock-In Protection)

    public func addSchedule(_ rule: ScheduleRule) {
        state.schedules.append(rule)
        save()
    }

    @discardableResult
    public func updateSchedule(_ rule: ScheduleRule, now: Date = Date()) -> Bool {
        guard let idx = state.schedules.firstIndex(where: { $0.id == rule.id }) else { return false }
        let existing = state.schedules[idx]
        if existing.isLockedIn(at: now) {
            // While locked in, disallow disabling or shortening lock-in
            if !rule.isEnabled {
                return false
            }
        }
        state.schedules[idx] = rule
        save()
        return true
    }

    @discardableResult
    public func toggleSchedule(id: UUID, now: Date = Date()) -> Bool {
        guard let idx = state.schedules.firstIndex(where: { $0.id == id }) else { return false }
        if state.schedules[idx].isLockedIn(at: now) && state.schedules[idx].isEnabled {
            return false
        }
        state.schedules[idx].isEnabled.toggle()
        save()
        return true
    }

    @discardableResult
    public func lockSchedule(id: UUID, hours: Int, now: Date = Date()) -> Bool {
        guard let idx = state.schedules.firstIndex(where: { $0.id == id }) else { return false }
        let target = now.addingTimeInterval(TimeInterval(hours * 3600))
        if let currentLock = state.schedules[idx].lockInUntil, currentLock > target {
            return false
        }
        state.schedules[idx].isEnabled = true
        state.schedules[idx].lockInUntil = target
        save()
        return true
    }

    @discardableResult
    public func deleteSchedule(id: UUID, now: Date = Date()) -> Bool {
        guard let existing = state.schedules.first(where: { $0.id == id }) else { return false }
        guard !existing.isLockedIn(at: now) else { return false }
        state.schedules.removeAll { $0.id == id }
        save()
        return true
    }

    // MARK: - Quick Lock

    public func activateQuickLock(
        durationMinutes: Int,
        appliesToAllApps: Bool = true,
        targetAppIDs: Set<UUID> = [],
        now: Date = Date()
    ) {
        let clamped = max(5, min(720, durationMinutes))
        let session = QuickLockSession(
            startedAt: now,
            endsAt: now.addingTimeInterval(TimeInterval(clamped * 60)),
            appliesToAllApps: appliesToAllApps,
            targetAppIDs: targetAppIDs
        )
        state.quickLock = session
        save()
    }

    public func clearQuickLock() {
        state.quickLock = nil
        save()
    }

    // MARK: - Emergency Config & Passes

    public func updateEmergencyConfig(_ config: EmergencyConfig) {
        state.emergencyConfig = config
        save()
        if !config.strictPassExpiryAlarm {
            PassEnforcementService.shared.disarm(deactivateAudio: true)
        }
    }

    @discardableResult
    public func issueInstantShortPass(for app: MonitoredApp, now: Date = Date()) -> EmergencyPass {
        let minutes = max(1, min(3, state.emergencyConfig.instantPassDurationMinutes))
        return issueEmergencyPass(
            for: app,
            reason: "極速短時通行（\(minutes) 分鐘）",
            durationMinutes: minutes,
            cooldownWaitedSeconds: 0,
            isInstantShortPass: true,
            now: now
        )
    }

    @discardableResult
    public func issueEmergencyPass(
        for app: MonitoredApp,
        reason: String,
        durationMinutes: Int,
        cooldownWaitedSeconds: Int,
        isInstantShortPass: Bool = false,
        fromActiveBreach: Bool = false,
        now: Date = Date()
    ) -> EmergencyPass {
        pruneExpiredSessions(now: now, saveIfChanged: false)

        let wasOverQuota = !isInstantShortPass && RuleEngine.isOverDailyQuota(in: state, at: now)
        let expiresAt = now.addingTimeInterval(TimeInterval(durationMinutes * 60))
        let pass = EmergencyPass(
            appID: app.id,
            appName: app.name,
            reason: reason.trimmingCharacters(in: .whitespacesAndNewlines),
            issuedAt: now,
            expiresAt: expiresAt
        )

        state.activePasses.removeAll { $0.appID == app.id }
        state.activePasses.append(pass)

        let log = EmergencyAuditLog(
            appID: app.id,
            appName: app.name,
            reason: pass.reason,
            durationMinutes: durationMinutes,
            cooldownWaitedSeconds: cooldownWaitedSeconds,
            frictionMode: state.emergencyConfig.frictionMode,
            wasOverQuota: wasOverQuota,
            isInstantShortPass: isInstantShortPass,
            fromActiveBreach: fromActiveBreach,
            timestamp: now
        )
        state.emergencyLogs.insert(log, at: 0)
        if state.emergencyLogs.count > 500 {
            state.emergencyLogs = Array(state.emergencyLogs.prefix(500))
        }
        save()
        return pass
    }

    public func revokeEmergencyPass(id: UUID) {
        if let existing = state.activePasses.first(where: { $0.id == id }) {
            PassEnforcementService.shared.disarm(forAppID: existing.appID, deactivateAudio: true)
            AlarmKitScheduler.shared.cancelPassExpiry(appID: existing.appID)
            NotificationService.shared.cancelEmergencyPassNotifications(for: existing.appID)
        }
        state.activePasses.removeAll { $0.id == id }
        save()
    }

    // MARK: - Alarm Settings, Custom Sounds & Breach History

    public func updateAlarmSettings(_ settings: AlarmSettings) {
        state.alarmSettings = settings
        save()
    }

    public func addCustomSound(_ item: CustomSoundItem, selectImmediately: Bool = true) {
        state.customSounds.insert(item, at: 0)
        if selectImmediately {
            state.alarmSettings.soundProfile = .customAudio
            state.alarmSettings.selectedCustomSoundID = item.id
        }
        save()
    }

    public func deleteCustomSound(id: UUID) {
        if let existing = state.customSounds.first(where: { $0.id == id }) {
            CustomAudioRecorder.deleteFile(for: existing)
        }
        state.customSounds.removeAll { $0.id == id }
        if state.alarmSettings.selectedCustomSoundID == id {
            if let next = state.customSounds.first {
                state.alarmSettings.selectedCustomSoundID = next.id
            } else {
                state.alarmSettings.selectedCustomSoundID = nil
                if state.alarmSettings.soundProfile == .customAudio {
                    state.alarmSettings.soundProfile = .classicAlarm
                }
            }
        }
        save()
    }

    // MARK: - Custom Media (Photos / GIFs)

    public func addCustomMedia(_ item: CustomMediaItem, selectImmediately: Bool = true) {
        state.customMedia.insert(item, at: 0)
        if state.alarmSettings.customMediaShuffleEnabled {
            state.alarmSettings.shuffledCustomMediaIDs.insert(item.id)
        }
        if selectImmediately {
            state.alarmSettings.selectedCustomMediaID = item.id
            state.alarmSettings.customBackdropEnabled = true
            if !state.alarmSettings.extremeRedWashEnabled {
                state.alarmSettings.theme = .customMedia
            }
        }
        save()
    }

    public func deleteCustomMedia(id: UUID) {
        if let existing = state.customMedia.first(where: { $0.id == id }) {
            CustomMediaManager.deleteFile(for: existing)
        }
        state.customMedia.removeAll { $0.id == id }
        state.alarmSettings.shuffledCustomMediaIDs.remove(id)
        if state.alarmSettings.selectedCustomMediaID == id {
            if let next = state.customMedia.first {
                state.alarmSettings.selectedCustomMediaID = next.id
            } else {
                state.alarmSettings.selectedCustomMediaID = nil
                state.alarmSettings.customBackdropEnabled = false
                if state.alarmSettings.theme == .customMedia {
                    state.alarmSettings.theme = state.alarmSettings.extremeRedWashEnabled ? .redAlert : .clinicalAudit
                }
            }
        }
        save()
    }

    // MARK: - Extreme Mode Gate & Settings PIN Lock

    public func unlockExtremeMode() {
        state.alarmSettings.extremeModeUnlocked = true
        save()
    }

    public func relockExtremeMode() {
        state.alarmSettings.extremeModeUnlocked = false
        state.alarmSettings.extremeRedWashEnabled = false
        if state.alarmSettings.theme.isExtreme {
            state.alarmSettings.theme = state.alarmSettings.customBackdropEnabled ? .customMedia : .clinicalAudit
        }
        if state.alarmSettings.soundProfile.isExtreme {
            state.alarmSettings.soundProfile = .classicAlarm
        }
        save()
    }

    // MARK: - Meeting Stealth Mode

    public func isMeetingSilentActive(at now: Date = Date()) -> Bool {
        guard let until = state.meetingSilentUntil else { return false }
        return until > now
    }

    public func meetingSilentRemainingSeconds(at now: Date = Date()) -> Int {
        guard let until = state.meetingSilentUntil, until > now else { return 0 }
        return max(0, Int(ceil(until.timeIntervalSince(now))))
    }

    public func setMeetingSilentMode(minutes: Int?, now: Date = Date()) {
        if let minutes, minutes > 0 {
            state.meetingSilentUntil = now.addingTimeInterval(TimeInterval(minutes * 60))
        } else {
            state.meetingSilentUntil = nil
        }
        save()
    }

    public static func hashPasscode(_ pin: String) -> String {
        let salted = "phonebia.pin.v1.\(pin)"
        let digest = SHA256.hash(data: Data(salted.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public func enableSettingsPasscode(_ pin: String) {
        let trimmed = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 4 else { return }
        state.settingsPasscodeHash = Self.hashPasscode(trimmed)
        state.settingsLockEnabled = true
        isSettingsUnlocked = true
        save()
    }

    @discardableResult
    public func unlockSettings(with pin: String) -> Bool {
        guard let expectedHash = state.settingsPasscodeHash else {
            isSettingsUnlocked = true
            return true
        }
        let candidate = Self.hashPasscode(pin.trimmingCharacters(in: .whitespacesAndNewlines))
        if candidate == expectedHash {
            isSettingsUnlocked = true
            return true
        }
        return false
    }

    @discardableResult
    public func disableSettingsPasscode(with pin: String) -> Bool {
        guard unlockSettings(with: pin) else { return false }
        state.settingsLockEnabled = false
        state.settingsPasscodeHash = nil
        isSettingsUnlocked = false
        save()
        return true
    }

    public func relockSettings() {
        if state.settingsLockEnabled && state.settingsPasscodeHash != nil {
            isSettingsUnlocked = false
        }
    }

    public func recordBreachStart(
        app: MonitoredApp,
        ruleTitle: String,
        escalationLevel: Int? = nil,
        quoteCategoryRaw: String? = nil,
        soundProfileRaw: String? = nil,
        at date: Date = Date()
    ) -> UUID {
        if let prevIdx = state.breachHistory.indices.first(where: { state.breachHistory[$0].outcome != .bypassedForCall }) {
            let delta = date.timeIntervalSince(state.breachHistory[prevIdx].triggeredAt)
            if delta >= 0 && delta <= AdaptiveInterventionEngine.reboundWindowSeconds {
                state.breachHistory[prevIdx].reboundedWithin30m = true
            }
        }

        let event = BreachEvent(
            appID: app.id,
            appName: app.name,
            triggeredAt: date,
            dismissedAt: nil,
            ruleTitle: ruleTitle,
            outcome: .dismissed,
            escalationLevel: escalationLevel,
            quoteCategoryRaw: quoteCategoryRaw,
            soundProfileRaw: soundProfileRaw
        )
        state.breachHistory.insert(event, at: 0)
        if state.breachHistory.count > 1000 {
            state.breachHistory = Array(state.breachHistory.prefix(1000))
        }
        save()
        return event.id
    }

    public func finalizeBreach(
        id: UUID,
        outcome: BreachOutcome,
        unlockMethod: String? = nil,
        dismissedAt: Date = Date()
    ) {
        guard let idx = state.breachHistory.firstIndex(where: { $0.id == id }) else { return }
        state.breachHistory[idx].dismissedAt = dismissedAt
        state.breachHistory[idx].outcome = outcome
        if let unlockMethod {
            state.breachHistory[idx].unlockMethod = unlockMethod
        }
        if state.breachHistory[idx].reboundedWithin30m == nil {
            state.breachHistory[idx].reboundedWithin30m = (outcome == .escalatedToEmergency)
        }
        save()
    }

    // MARK: - Tracked App Sessions

    public func startTrackedSession(
        app: MonitoredApp,
        intentPurpose: String,
        grantedMinutes: Int? = nil,
        isEmergencyPass: Bool = false,
        at date: Date = Date()
    ) {
        if let existing = state.activeTrackedSession, existing.appID != app.id {
            _ = settleActiveTrackedSession(at: date)
        }
        state.activeTrackedSession = TrackedAppSession(
            appID: app.id,
            appName: app.name,
            openedAt: date,
            intentPurpose: intentPurpose,
            grantedMinutes: grantedMinutes,
            isEmergencyPass: isEmergencyPass
        )
        save()
    }

    @discardableResult
    public func settleActiveTrackedSession(at date: Date = Date(), maxSeconds: Int = 3600) -> AppUsageRecord? {
        guard let session = state.activeTrackedSession else { return nil }
        let clampedElapsed = min(maxSeconds, max(0, Int(date.timeIntervalSince(session.openedAt))))
        let record = AppUsageRecord(
            appID: session.appID,
            appName: session.appName,
            openedAt: session.openedAt,
            closedAt: max(session.openedAt, date),
            durationSeconds: clampedElapsed,
            intentPurpose: session.intentPurpose,
            isEmergencyPass: session.isEmergencyPass
        )
        state.usageRecords.insert(record, at: 0)
        if state.usageRecords.count > 1000 {
            state.usageRecords = Array(state.usageRecords.prefix(1000))
        }
        state.activeTrackedSession = nil
        save()
        return record
    }

    // MARK: - Escalation & Nightly Poster NG Seal

    public func updateEscalationState(_ newState: EscalationState) {
        state.escalationState = newState
        save()
    }

    public func refreshEscalationDecay(now: Date = Date()) {
        let decayed = EscalationEngine.applyingDecay(to: state.escalationState, at: now)
        if decayed != state.escalationState {
            state.escalationState = decayed
            save()
        }
    }

    public func seizeTonightPosterAsNG(at date: Date = Date()) {
        state.isTonightPosterSeizedNG = true
        state.tonightPosterSeizedAt = date
        let key = PosterEngine.dayKey(for: date)
        for idx in state.cinemaArchive.posters.indices where state.cinemaArchive.posters[idx].dayKey == key {
            state.cinemaArchive.posters[idx].isSeizedNG = true
        }
        save()
    }

    public func redeemTonightPosterNG() {
        state.isTonightPosterSeizedNG = false
        state.tonightPosterSeizedAt = nil
        let now = Date()
        for idx in state.cinemaArchive.posters.indices where state.cinemaArchive.posters[idx].isSeizedNG {
            state.cinemaArchive.posters[idx].isSeizedNG = false
            state.cinemaArchive.posters[idx].redeemedAt = now
            if let asset = state.cinemaArchive.posters[idx].artworkAssetName {
                state.cinemaArchive.discoveredArtworks.insert(asset)
            }
        }
        save()
    }

    public func weeklyBreachCount(for appID: UUID, now: Date = Date()) -> Int {
        let cutoff = now.addingTimeInterval(-7 * 24 * 3600)
        return state.breachHistory.filter {
            $0.appID == appID && $0.triggeredAt >= cutoff
        }.count
    }

    // MARK: - Filming Focus Sessions & Cinema Profile

    @discardableResult
    public func startFilmingSession(
        title: String,
        durationMinutes: Int,
        now: Date = Date()
    ) -> FocusTimerSession {
        pruneExpiredSessions(now: now, saveIfChanged: false)
        let clamped = max(5, min(180, durationMinutes))
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = trimmedTitle.isEmpty
            ? "無題場次 #\(RuleEngine.todayFocusSessionCount(in: state, at: now) + 1)"
            : trimmedTitle

        let targetEndAt = now.addingTimeInterval(TimeInterval(clamped * 60))
        let session = FocusTimerSession(
            title: resolvedTitle,
            startedAt: now,
            targetEndAt: targetEndAt,
            durationMinutes: clamped,
            isActive: true
        )
        state.activeFocusSession = session
        state.cinemaProfile.defaultFilmingMinutes = clamped
        state.quickLock = QuickLockSession(
            startedAt: now,
            endsAt: targetEndAt,
            appliesToAllApps: true,
            targetAppIDs: []
        )
        save()
        LiveActivityManager.shared.startFilmingActivity(
            session: session,
            lockedAppCount: state.monitoredApps.filter(\.isEnabled).count
        )
        Task {
            _ = await AlarmKitScheduler.shared.scheduleFilmingCompletion(session: session)
        }
        return session
    }

    @discardableResult
    public func stopFilmingSessionEarly(now: Date = Date()) -> CompletedFocusReel? {
        guard let focus = state.activeFocusSession else { return nil }
        let elapsedSec = focus.elapsedSeconds(at: now)
        state.activeFocusSession = nil
        if let ql = state.quickLock, ql.endsAt == focus.targetEndAt {
            state.quickLock = nil
        }
        LiveActivityManager.shared.endAllFilmingActivities()
        AlarmKitScheduler.shared.cancelFilmingCompletion()

        var recordedReel: CompletedFocusReel?
        if elapsedSec >= 60 {
            let reel = CompletedFocusReel(
                title: focus.title,
                startedAt: focus.startedAt,
                endedAt: now,
                durationMinutes: max(1, elapsedSec / 60),
                completedNormally: false
            )
            state.completedFocusReels.insert(reel, at: 0)
            if state.completedFocusReels.count > 500 {
                state.completedFocusReels = Array(state.completedFocusReels.prefix(500))
            }
            recordedReel = reel
        }
        save()
        return recordedReel
    }

    public func updateUserBirthYear(_ year: Int?) {
        if let year {
            state.cinemaProfile.userBirthYear = max(1930, min(2020, year))
        } else {
            state.cinemaProfile.userBirthYear = nil
        }
        save()
    }

    // MARK: - Flashcards, Learning Redirects & QR Key

    @discardableResult
    public func addOrMergeFlashcardDeck(
        name: String,
        sourceType: FlashcardSourceType,
        cards: [Flashcard],
        at now: Date = Date()
    ) -> FlashcardDeck {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = cleanName.isEmpty ? "匯入牌組" : cleanName

        if let idx = state.flashcardDecks.firstIndex(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == resolvedName.lowercased()
        }) {
            var existing = state.flashcardDecks[idx]
            var seenKeys = Set(existing.cards.map { card in
                card.guid ?? "\(card.front.lowercased())::\(card.back.lowercased())"
            })
            for card in cards {
                let key = card.guid ?? "\(card.front.lowercased())::\(card.back.lowercased())"
                if !seenKeys.contains(key) {
                    seenKeys.insert(key)
                    existing.cards.append(card)
                }
            }
            existing.updatedAt = now
            state.flashcardDecks[idx] = existing
            save()
            return existing
        }

        let deck = FlashcardDeck(
            name: resolvedName,
            sourceType: sourceType,
            cards: cards,
            createdAt: now,
            updatedAt: now
        )
        state.flashcardDecks.insert(deck, at: 0)
        save()
        return deck
    }

    public func deleteFlashcardDeck(id: UUID) {
        state.flashcardDecks.removeAll { $0.id == id }
        save()
    }

    public func recordFlashcardReview(
        deckID: UUID,
        cardID: UUID,
        quality: Int,
        at now: Date = Date()
    ) {
        guard let deckIdx = state.flashcardDecks.firstIndex(where: { $0.id == deckID }),
              let cardIdx = state.flashcardDecks[deckIdx].cards.firstIndex(where: { $0.id == cardID }) else {
            return
        }
        let updated = SM2Scheduler.review(
            card: state.flashcardDecks[deckIdx].cards[cardIdx],
            quality: quality,
            at: now
        )
        state.flashcardDecks[deckIdx].cards[cardIdx] = updated
        state.flashcardDecks[deckIdx].updatedAt = now
        save()
    }

    public func updateLearningRedirectTargets(_ targets: [LearningRedirectTarget]) {
        state.learningRedirectTargets = targets
        save()
    }

    public func setPendingRedirectClaim(_ claim: RedirectPendingClaim?) {
        state.pendingRedirectClaim = claim
        save()
    }

    @discardableResult
    public func recordDoubleBonusGrant(
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        if let date = state.dailyDoubleBonusDate, !calendar.isDate(date, inSameDayAs: now) {
            state.dailyDoubleBonusCount = 0
        }
        state.dailyDoubleBonusDate = now
        guard state.dailyDoubleBonusCount < 3 else {
            save()
            return false
        }
        state.dailyDoubleBonusCount += 1
        state.totalDoubleBonusCredits += 1
        save()
        return true
    }

    public func updateQRKeyConfig(_ config: QRKeyConfig) {
        state.qrKeyConfig = config
        save()
    }

    public func regenerateQRKeyToken() {
        state.qrKeyConfig.secretToken = UUID().uuidString
        save()
    }

    // MARK: - Cinema Archive (Dailies & Nightly Posters)

    @discardableResult
    public func refreshUnlockedPosterStyles(
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Set<PosterGenreStyle> {
        let evaluated = PosterEngine.evaluateUnlockedStyles(in: state, at: date, calendar: calendar)
        state.cinemaArchive.unlockedStyles = Set(evaluated.map(\.rawValue))
        save()
        return evaluated
    }

    @discardableResult
    public func claimTodayDailiesCard(
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> DailiesCard? {
        guard PosterEngine.canClaimDailies(in: state, at: date, calendar: calendar) else {
            return nil
        }
        let card = PosterEngine.generateDailiesCard(in: state, at: date, calendar: calendar)
        state.cinemaArchive.dailiesCards.insert(card, at: 0)
        if state.cinemaArchive.dailiesCards.count > 365 {
            state.cinemaArchive.dailiesCards = Array(state.cinemaArchive.dailiesCards.prefix(365))
        }
        save()
        return card
    }

    @discardableResult
    public func developTonightPoster(
        preferredTemplate: PosterLayoutTemplate? = nil,
        preferredStyle: PosterGenreStyle? = nil,
        useWeightedGacha: Bool = true,
        at date: Date = Date(),
        calendar: Calendar = .current,
        randomUnit: Double? = nil
    ) -> CinemaPoster {
        pruneExpiredSessions(now: date, saveIfChanged: false)
        let key = PosterEngine.dayKey(for: date, calendar: calendar)
        if preferredTemplate == nil && preferredStyle == nil,
           let existing = state.cinemaArchive.posters.first(where: { $0.dayKey == key }),
           !existing.isSeizedNG {
            return existing
        }

        let unlocked = PosterEngine.evaluateUnlockedStyles(in: state, at: date, calendar: calendar)
        state.cinemaArchive.unlockedStyles = Set(unlocked.map(\.rawValue))

        let isUnitTest = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        let catalogEntries = isUnitTest ? PosterArtworkCatalog.allEntries : RemotePosterAtlasService.shared.mergedCatalogEntries
        let themes = isUnitTest ? PosterThemeDefinition.builtInThemes : RemotePosterAtlasService.shared.mergedThemes

        let poster = PosterEngine.generateNightlyPoster(
            in: state,
            preferredTemplate: preferredTemplate,
            preferredStyle: preferredStyle,
            catalogEntries: catalogEntries,
            themes: themes,
            useWeightedGacha: useWeightedGacha,
            at: date,
            calendar: calendar,
            randomUnit: randomUnit
        )
        state.cinemaArchive.posters.removeAll { $0.dayKey == poster.dayKey }
        state.cinemaArchive.posters.insert(poster, at: 0)
        if !poster.isSeizedNG, let asset = poster.artworkAssetName {
            state.cinemaArchive.discoveredArtworks.insert(asset)
        }
        if poster.rarity.tierRank >= PosterRarity.festivalSelect.tierRank {
            state.cinemaArchive.daysSinceFestivalOrHigher = 0
        } else {
            state.cinemaArchive.daysSinceFestivalOrHigher += 1
        }
        if poster.rarity == .palmeOr {
            state.cinemaArchive.daysSincePalmeOr = 0
        } else {
            state.cinemaArchive.daysSincePalmeOr += 1
        }
        if !poster.title.isEmpty {
            state.cinemaArchive.recentTitleHistory.insert(poster.title, at: 0)
            if state.cinemaArchive.recentTitleHistory.count > 30 {
                state.cinemaArchive.recentTitleHistory = Array(state.cinemaArchive.recentTitleHistory.prefix(30))
            }
        }
        if let themeID = poster.themeID {
            state.cinemaArchive.recentThemeIDs.insert(themeID, at: 0)
            if state.cinemaArchive.recentThemeIDs.count > 5 {
                state.cinemaArchive.recentThemeIDs = Array(state.cinemaArchive.recentThemeIDs.prefix(5))
            }
        }
        if let asset = poster.artworkAssetName {
            state.cinemaArchive.recentAssetIDs.insert(asset, at: 0)
            if state.cinemaArchive.recentAssetIDs.count > 10 {
                state.cinemaArchive.recentAssetIDs = Array(state.cinemaArchive.recentAssetIDs.prefix(10))
            }
        }
        if state.cinemaArchive.posters.count > 365 {
            state.cinemaArchive.posters = Array(state.cinemaArchive.posters.prefix(365))
        }
        if !isUnitTest {
            NotificationService.shared.cancelNightlyDarkroomReminder()
        }
        save()
        return poster
    }

    public func seedPreviewArchiveIfEmptyForCIScreenshot(now: Date = Date()) {
        state.cinemaArchive.discoveredArtworks.formUnion([
            "poster_art_kodak_study",
            "poster_art_midnight_window",
            "poster_art_palme_gold",
            "poster_art_nordic_fog",
            "poster_art_nouvelle_vague"
        ])
        if state.completedFocusReels.isEmpty {
            state.completedFocusReels.append(
                CompletedFocusReel(
                    title: "內科學導讀",
                    startedAt: now.addingTimeInterval(-3600),
                    endedAt: now.addingTimeInterval(-900),
                    durationMinutes: 45,
                    completedNormally: true
                )
            )
        }
        let key = PosterEngine.dayKey(for: now)
        if state.cinemaArchive.dailiesCards.isEmpty {
            state.cinemaArchive.dailiesCards.append(
                DailiesCard(
                    dayKey: key,
                    createdAt: now,
                    focusMinutes: 45,
                    focusSessions: 1,
                    blockedCount: 3,
                    stickerTitle: "金馬場記板",
                    stickerSymbol: "clapperboard.fill",
                    note: "上午膠捲曝光紮實，今晚適合在暗房沖洗一張高對比精品海報。"
                )
            )
        }
        if state.cinemaArchive.posters.isEmpty {
            state.cinemaArchive.posters = [
                CinemaPoster(
                    dayKey: key,
                    createdAt: now,
                    title: "《內科學導讀的勝利》",
                    subtitle: "在夜間檯燈的一束光裡，為自己保留四十五分鐘不被打斷的思考。",
                    directorCredit: "導演：你｜擊退誘惑 3 次｜有效鏡頭 45 分鐘",
                    layoutTemplate: .boldTypographicFullbleed,
                    genreStyle: .kodakWarmDoc,
                    rarity: .palmeOr,
                    artworkAssetName: "poster_art_kodak_study",
                    focusMinutes: 45,
                    blockedCount: 3,
                    soberPercent: 98,
                    isSeizedNG: false
                ),
                CinemaPoster(
                    dayKey: "2026-12-13",
                    createdAt: now.addingTimeInterval(-86400),
                    title: "《凌晨兩點的清醒者》",
                    subtitle: "在城市最安靜的 35mm 底片上，留下 60 分鐘純粹星光。",
                    directorCredit: "導演：你｜擊退誘惑 4 次｜有效鏡頭 60 分鐘",
                    layoutTemplate: .tealOrangeSplit,
                    genreStyle: .midnightNeon,
                    rarity: .festivalSelect,
                    artworkAssetName: "poster_art_midnight_window",
                    focusMinutes: 60,
                    blockedCount: 4,
                    soberPercent: 99,
                    isSeizedNG: false
                ),
                CinemaPoster(
                    dayKey: "2026-12-12",
                    createdAt: now.addingTimeInterval(-172800),
                    title: "《35mm 的安靜白晝》",
                    subtitle: "把大拇指的衝動留在暗房門外，今天依然是自己人生的導演。",
                    directorCredit: "導演：你｜擊退誘惑 2 次｜有效鏡頭 25 分鐘",
                    layoutTemplate: .festivalLaurelSpotlight,
                    genreStyle: .imaxGold,
                    rarity: .silverPrint,
                    artworkAssetName: "poster_art_palme_gold",
                    focusMinutes: 25,
                    blockedCount: 2,
                    soberPercent: 96,
                    isSeizedNG: false
                )
            ]
        }
    }

    // MARK: - Onboarding & SideStore 7-Day Signature Tracker

    public func completeOnboarding() {
        state.hasCompletedOnboarding = true
        save()
    }

    public func markResignedNow(now: Date = Date()) {
        state.lastSignedAt = now
        save()
    }

    public func signatureExpirationInfo(bundle: Bundle = .main) -> ProvisioningProfileInfo {
        ProvisioningProfileReader.resolveSignatureExpiration(
            fallbackLastSignedAt: state.lastSignedAt,
            bundle: bundle
        )
    }

    public func daysUntilSignatureExpiry(now: Date = Date(), bundle: Bundle = .main) -> Int {
        let info = signatureExpirationInfo(bundle: bundle)
        return ProvisioningProfileReader.daysRemaining(until: info.expirationDate, now: now)
    }

    public func clearAnalyticsHistory() {
        state.breachHistory.removeAll()
        state.emergencyLogs.removeAll()
        state.usageRecords.removeAll()
        state.activeTrackedSession = nil
        state.completedFocusReels.removeAll()
        state.escalationState = EscalationState()
        state.isTonightPosterSeizedNG = false
        state.tonightPosterSeizedAt = nil
        save()
    }
}
