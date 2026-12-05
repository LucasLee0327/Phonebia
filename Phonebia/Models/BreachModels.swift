import Foundation

public enum BreachOutcome: String, Codable, Hashable, Sendable {
    case dismissed = "dismissed"
    case escalatedToEmergency = "escalatedToEmergency"
    case abortedInGraceWindow = "abortedInGraceWindow"

    public var displayName: String {
        switch self {
        case .dismissed: return "成功擊退"
        case .escalatedToEmergency: return "轉入緊急通道"
        case .abortedInGraceWindow: return "緩衝退回"
        }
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

    public init(
        schemaVersion: Int = 1,
        monitoredApps: [MonitoredApp] = [],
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
        hasCompletedOnboarding: Bool = false
    ) {
        self.schemaVersion = schemaVersion
        self.monitoredApps = monitoredApps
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
