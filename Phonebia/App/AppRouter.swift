import Foundation
import Observation

public enum RootTab: Int, CaseIterable, Hashable, Identifiable {
    case monitor = 0
    case rules = 1
    case emergency = 2
    case studio = 3
    case insights = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .monitor: return "監控"
        case .rules: return "規則"
        case .emergency: return "緊急"
        case .studio: return "警報"
        case .insights: return "紀錄"
        }
    }

    public var symbolName: String {
        switch self {
        case .monitor: return "dot.radiowaves.left.and.right"
        case .rules: return "clock.badge.exclamationmark"
        case .emergency: return "key.radiowaves.forward"
        case .studio: return "waveform.path.ecg"
        case .insights: return "chart.bar.xaxis"
        }
    }
}

@MainActor
@Observable
public final class AppRouter {
    public static let shared = AppRouter()

    public var selectedTab: RootTab = .monitor
    public var emergencyPreselectedAppID: UUID?
    public var emergencyFromActiveBreach: Bool = false
    public var presentOnboardingWizard: Bool = false
    public var presentQuickLockSheet: Bool = false

    private init() {}

    public func routeToSilentEmergencyPass(forAppID appID: UUID?) {
        // Ensure zero alarm sound when intentionally opening silent Emergency Pass
        AlarmCoordinator.shared.dismissActiveBreach(outcome: .escalatedToEmergency)
        AlarmAudioEngine.shared.stop(restoreVolume: true)
        emergencyPreselectedAppID = appID
        emergencyFromActiveBreach = false
        selectedTab = .emergency
    }

    public func routeToEmergencyPassFromBreach(forAppID appID: UUID?) {
        AlarmCoordinator.shared.dismissActiveBreach(outcome: .escalatedToEmergency)
        AlarmAudioEngine.shared.stop(restoreVolume: true)
        emergencyPreselectedAppID = appID
        emergencyFromActiveBreach = true
        selectedTab = .emergency
    }

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "phonebia" else { return }
        let host = url.host?.lowercased() ?? ""
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let appParam = components?.queryItems?.first(where: { $0.name == "app" })?.value
        let siteParam = components?.queryItems?.first(where: { $0.name == "site" })?.value

        let store = PhonebiaStore.shared
        store.reloadFromDisk()

        switch host {
        case "alarm":
            if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
                return
            }
            let targetApp: MonitoredApp
            if let siteParam, !siteParam.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let domain = BlockedWebsite.normalizeDomain(siteParam)
                let websiteName = "網站：\(domain)"
                targetApp = store.findApp(named: websiteName) ?? MonitoredApp(
                    name: websiteName,
                    urlScheme: "https://\(domain)",
                    symbolName: "globe",
                    accentHex: "#FF3B1D"
                )
            } else if let appParam, let matched = store.findApp(named: appParam) {
                targetApp = matched
            } else if let first = store.state.monitoredApps.first {
                targetApp = first
            } else {
                targetApp = MonitoredAppPreset.catalog[0].toMonitoredApp()
            }

            let ruleTitle: String
            if let siteParam, !siteParam.isEmpty {
                let activeSchedule = store.state.schedules.first { $0.isEnabled && $0.isActive(at: Date()) }
                ruleTitle = activeSchedule?.title ?? "Safari 網站封鎖"
            } else {
                let decision = RuleEngine.evaluate(appID: targetApp.id, in: store.state)
                if case .blocked(let reason, _) = decision {
                    ruleTitle = reason.title
                } else {
                    ruleTitle = "手動觸發警戒"
                }
            }
            AlarmCoordinator.shared.triggerBreach(app: targetApp, ruleTitle: ruleTitle)

        case "emergency":
            if let siteParam, !siteParam.isEmpty {
                let domain = BlockedWebsite.normalizeDomain(siteParam)
                let matchedID = store.findApp(named: "網站：\(domain)")?.id
                routeToSilentEmergencyPass(forAppID: matchedID)
            } else {
                let matchedID = appParam.flatMap { store.findApp(named: $0)?.id }
                routeToSilentEmergencyPass(forAppID: matchedID)
            }

        case "synced":
            store.markSafariSyncedNow()

        case "wizard":
            presentOnboardingWizard = true

        default:
            break
        }
    }
}
