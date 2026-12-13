import AppIntents
import Foundation

/// Runs silently in the background (`openAppWhenRun = false`) when an iOS "App Closed" automation fires.
/// Tells Phonebia the user left the controlled app so the background expiry alarm guard disarms cleanly
/// (and optionally revokes the remaining pass time if `autoRevokePassOnAppClose` is enabled).
public struct NotifyAppClosedIntent: AppIntent {
    public static let title: LocalizedStringResource = "通知 Phonebia 已離開受控 App"
    public static let description = IntentDescription(
        "搭配 iOS 捷徑「關閉 App」自動化使用。通知 Phonebia 你已離開受控 App，立即解除背景到期警報守衛（可於緊急通道設定勾選同時收回剩餘通行時間）。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "關閉的 App 名稱（選填）")
    public var appNameOverride: String?

    @Parameter(title: "指定受控 App（選填）")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()

        let resolvedApp: MonitoredApp?
        if let name = appNameOverride,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            resolvedApp = store.findApp(named: name)
        } else if let targetApp {
            resolvedApp = store.findApp(id: targetApp.id)
        } else if let last = store.state.lastDetectedAppName {
            resolvedApp = store.findApp(named: last)
        } else {
            resolvedApp = nil
        }

        guard let app = resolvedApp else {
            return .result()
        }

        let now = Date()
        PassEnforcementService.shared.markAppClosed(appID: app.id, at: now)

        if store.state.emergencyConfig.autoRevokePassOnAppClose {
            let matchingPasses = store.state.activePasses.filter { $0.appID == app.id }
            for pass in matchingPasses {
                store.revokeEmergencyPass(id: pass.id)
            }
        }

        return .result()
    }
}
