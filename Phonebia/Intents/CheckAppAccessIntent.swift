import AppIntents
import Foundation

/// Runs silently in the background (`openAppWhenRun = false`) inside an iOS Shortcuts Automation.
/// Returns `true` when the app IS currently restricted and the Shortcut should trigger `TriggerAlarmIntent`.
/// Returns `false` when outside restricted hours or covered by an active silent Emergency Pass (zero flicker).
public struct CheckAppAccessIntent: AppIntent {
    public static let title: LocalizedStringResource = "檢查 Phonebia 是否應攔截 App"
    public static let description = IntentDescription(
        "於背景靜默判斷目標 App 目前是否處於禁止時段。若回傳「是」，代表需要立即啟動警報；若回傳「否」（例如開放時段或持緊急通行證），則無閃爍放行。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "受控 App")
    public var targetApp: MonitoredAppEntity?

    @Parameter(title: "或輸入 App 名稱（選填）")
    public var appNameOverride: String?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        store.pruneExpiredSessions(now: Date(), saveIfChanged: true)

        let decision: AccessDecision
        if let targetApp {
            decision = RuleEngine.evaluate(appID: targetApp.id, in: store.state, at: Date())
        } else if let name = appNameOverride, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            decision = RuleEngine.evaluate(appName: name, in: store.state, at: Date())
        } else if let first = store.state.monitoredApps.first {
            decision = RuleEngine.evaluate(appID: first.id, in: store.state, at: Date())
        } else {
            decision = .allowed(.notMonitored)
        }

        return .result(value: decision.isBlocked)
    }
}
