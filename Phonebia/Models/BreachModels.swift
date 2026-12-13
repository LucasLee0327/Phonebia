import Foundation

public enum BreachOutcome: String, Codable, Hashable, Sendable {
    case dismissed = "dismissed"
    case escalatedToEmergency = "escalatedToEmergency"
    case abortedInGraceWindow = "abortedInGraceWindow"
    case bypassedForCall = "bypassedForCall"

    public var displayName: String {
        switch self {
        case .dismissed: return "成功擊退"
        case .escalatedToEmergency: return "轉入緊急通道"
        case .abortedInGraceWindow: return "緩衝退回"
        case .bypassedForCall: return "通話自動放行"
        }
    }

    public var countsAsBlocked: Bool {
        self == .dismissed || self == .abortedInGraceWindow
    }
}

public struct BreachEvent: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var triggeredAt: Date
    public var dismissedAt: Date?
    public var ruleTitle: String
    public var outcome: BreachOutcome

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        triggeredAt: Date = Date(),
        dismissedAt: Date? = nil,
        ruleTitle: String,
        outcome: BreachOutcome = .dismissed
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.triggeredAt = triggeredAt
        self.dismissedAt = dismissedAt
        self.ruleTitle = ruleTitle
        self.outcome = outcome
    }

    public var exposureSeconds: Int {
        guard let dismissedAt else { return 0 }
        return max(0, Int(dismissedAt.timeIntervalSince(triggeredAt)))
    }
}

public struct QuickLockSession: Codable, Hashable, Sendable {
    public var startedAt: Date
    public var endsAt: Date
    public var appliesToAllApps: Bool
    public var targetAppIDs: Set<UUID>

    public init(
        startedAt: Date = Date(),
        endsAt: Date,
        appliesToAllApps: Bool = true,
        targetAppIDs: Set<UUID> = []
    ) {
        self.startedAt = startedAt
        self.endsAt = endsAt
        self.appliesToAllApps = appliesToAllApps
        self.targetAppIDs = targetAppIDs
    }

    public func isActive(for appID: UUID, at date: Date = Date()) -> Bool {
        guard endsAt > date else { return false }
        return appliesToAllApps || targetAppIDs.contains(appID)
    }

    public func remainingSeconds(at date: Date = Date()) -> Int {
        max(0, Int(ceil(endsAt.timeIntervalSince(date))))
    }
}

public struct PhonebiaState: Codable, Hashable, Sendable {
    public var schemaVersion: Int
    public var monitoredApps: [MonitoredApp]
    public var blockedWebsites: [BlockedWebsite]
    public var schedules: [ScheduleRule]
    public var emergencyConfig: EmergencyConfig
    public var activePasses: [EmergencyPass]
    public var quickLock: QuickLockSession?
    public var alarmSettings: AlarmSettings
    public var customSounds: [CustomSoundItem]
    public var customMedia: [CustomMediaItem]
    public var settingsPasscodeHash: String?
    public var settingsLockEnabled: Bool
    public var breachHistory: [BreachEvent]
    public var emergencyLogs: [EmergencyAuditLog]
    public var lastSignedAt: Date
    public var hasCompletedOnboarding: Bool
    public var universalShortcutConfigured: Bool
    public var autoRegisterDetectedApps: Bool
    public var lastDetectedAppName: String?
    public var safariAutoTriggerAlarm: Bool
    public var lastSafariSyncedAt: Date?
    public var allowAccessDuringCalls: Bool

    public init(
        schemaVersion: Int = 2,
        monitoredApps: [MonitoredApp] = [],
        blockedWebsites: [BlockedWebsite] = [],
        schedules: [ScheduleRule] = [],
        emergencyConfig: EmergencyConfig = EmergencyConfig(),
        activePasses: [EmergencyPass] = [],
        quickLock: QuickLockSession? = nil,
        alarmSettings: AlarmSettings = AlarmSettings(),
        customSounds: [CustomSoundItem] = [],
        customMedia: [CustomMediaItem] = [],
        settingsPasscodeHash: String? = nil,
        settingsLockEnabled: Bool = false,
        breachHistory: [BreachEvent] = [],
        emergencyLogs: [EmergencyAuditLog] = [],
        lastSignedAt: Date = Date(),
        hasCompletedOnboarding: Bool = false,
        universalShortcutConfigured: Bool = false,
        autoRegisterDetectedApps: Bool = true,
        lastDetectedAppName: String? = nil,
        safariAutoTriggerAlarm: Bool = true,
        lastSafariSyncedAt: Date? = nil,
        allowAccessDuringCalls: Bool = true
    ) {
        self.schemaVersion = schemaVersion
        self.monitoredApps = monitoredApps
        self.blockedWebsites = blockedWebsites
        self.schedules = schedules
        self.emergencyConfig = emergencyConfig
        self.activePasses = activePasses
        self.quickLock = quickLock
        self.alarmSettings = alarmSettings
        self.customSounds = customSounds
        self.customMedia = customMedia
        self.settingsPasscodeHash = settingsPasscodeHash
        self.settingsLockEnabled = settingsLockEnabled
        self.breachHistory = breachHistory
        self.emergencyLogs = emergencyLogs
        self.lastSignedAt = lastSignedAt
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.universalShortcutConfigured = universalShortcutConfigured
        self.autoRegisterDetectedApps = autoRegisterDetectedApps
        self.lastDetectedAppName = lastDetectedAppName
        self.safariAutoTriggerAlarm = safariAutoTriggerAlarm
        self.lastSafariSyncedAt = lastSafariSyncedAt
        self.allowAccessDuringCalls = allowAccessDuringCalls
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        self.monitoredApps = try container.decodeIfPresent([MonitoredApp].self, forKey: .monitoredApps) ?? []
        self.blockedWebsites = try container.decodeIfPresent([BlockedWebsite].self, forKey: .blockedWebsites) ?? []
        self.schedules = try container.decodeIfPresent([ScheduleRule].self, forKey: .schedules) ?? []
        self.emergencyConfig = try container.decodeIfPresent(EmergencyConfig.self, forKey: .emergencyConfig) ?? EmergencyConfig()
        self.activePasses = try container.decodeIfPresent([EmergencyPass].self, forKey: .activePasses) ?? []
        self.quickLock = try container.decodeIfPresent(QuickLockSession.self, forKey: .quickLock)
        self.alarmSettings = try container.decodeIfPresent(AlarmSettings.self, forKey: .alarmSettings) ?? AlarmSettings()
        self.customSounds = try container.decodeIfPresent([CustomSoundItem].self, forKey: .customSounds) ?? []
        self.customMedia = try container.decodeIfPresent([CustomMediaItem].self, forKey: .customMedia) ?? []
        self.settingsPasscodeHash = try container.decodeIfPresent(String.self, forKey: .settingsPasscodeHash)
        self.settingsLockEnabled = try container.decodeIfPresent(Bool.self, forKey: .settingsLockEnabled) ?? false
        self.breachHistory = try container.decodeIfPresent([BreachEvent].self, forKey: .breachHistory) ?? []
        self.emergencyLogs = try container.decodeIfPresent([EmergencyAuditLog].self, forKey: .emergencyLogs) ?? []
        self.lastSignedAt = try container.decodeIfPresent(Date.self, forKey: .lastSignedAt) ?? Date()
        self.hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        self.universalShortcutConfigured = try container.decodeIfPresent(Bool.self, forKey: .universalShortcutConfigured) ?? false
        self.autoRegisterDetectedApps = try container.decodeIfPresent(Bool.self, forKey: .autoRegisterDetectedApps) ?? true
        self.lastDetectedAppName = try container.decodeIfPresent(String.self, forKey: .lastDetectedAppName)
        self.safariAutoTriggerAlarm = try container.decodeIfPresent(Bool.self, forKey: .safariAutoTriggerAlarm) ?? true
        self.lastSafariSyncedAt = try container.decodeIfPresent(Date.self, forKey: .lastSafariSyncedAt)
        self.allowAccessDuringCalls = try container.decodeIfPresent(Bool.self, forKey: .allowAccessDuringCalls) ?? true
    }

    public static func seededDefault(now: Date = Date()) -> PhonebiaState {
        let facebook = MonitoredAppPreset.catalog[0].toMonitoredApp(strictness: .standard)
        let instagram = MonitoredAppPreset.catalog[1].toMonitoredApp(strictness: .standard)

        let overnightSchedule = ScheduleRule(
            title: "深夜戒嚴時段",
            startMinute: 23 * 60 + 30,
            endMinute: 7 * 60,
            weekdays: Weekday.allDays,
            appliesToAllApps: true,
            isEnabled: true
        )

        let daytimeFocusSchedule = ScheduleRule(
            title: "平日專注黃金時段",
            startMinute: 9 * 60,
            endMinute: 12 * 60,
            weekdays: Weekday.weekdays,
            appliesToAllApps: true,
            isEnabled: false
        )

        return PhonebiaState(
            schemaVersion: 1,
            monitoredApps: [facebook, instagram],
            schedules: [overnightSchedule, daytimeFocusSchedule],
            emergencyConfig: EmergencyConfig(),
            activePasses: [],
            quickLock: nil,
            alarmSettings: AlarmSettings(),
            breachHistory: [],
            emergencyLogs: [],
            lastSignedAt: now,
            hasCompletedOnboarding: false
        )
    }
}
