import SwiftUI

@main
public struct PhonebiaApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared
    @State private var router = AppRouter.shared

    public init() {
        CallStateMonitor.shared.start()
    }

    public var body: some Scene {
        WindowGroup {
            RootTabView()
                .tint(CinemaTheme.kodakGold)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    router.handleDeepLink(url)
                }
                .fullScreenCover(item: $coordinator.activeBreach) { session in
                    CinemaBreachOverlayView(session: session)
                        .interactiveDismissDisabled(true)
                }
                .fullScreenCover(item: $coordinator.aftermathSummary) { summary in
                    CalmAftermathView(summary: summary)
                }
                .sheet(isPresented: $router.presentEmergencySheet) {
                    EmergencyPassView(isPresentedAsSheet: true)
                }
                .sheet(isPresented: $router.presentOnboardingWizard) {
                    ShortcutsWizardView()
                }
                .sheet(isPresented: $router.presentQuickLockSheet) {
                    QuickLockSheet()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        store.reloadFromDisk()
                        store.pruneExpiredSessions(now: Date(), saveIfChanged: true)
                        PassEnforcementService.shared.syncActivePasses()
                        coordinator.handleSceneDidBecomeActive()
                        LearningRedirectService.shared.evaluateReturnOnActive(store: store)
                    case .background:
                        coordinator.handleSceneDidEnterBackground()
                    default:
                        break
                    }
                }
                .task {
                    _ = await NotificationService.shared.requestAuthorization()
                    let signatureInfo = store.signatureExpirationInfo()
                    NotificationService.shared.scheduleSideStoreResignReminder(
                        expirationDate: signatureInfo.expirationDate
                    )
                }
        }
    }
}
