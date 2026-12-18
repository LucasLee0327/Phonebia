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
                .fullScreenCover(isPresented: $router.presentYearInReview) {
                    YearInReviewView()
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
                .sheet(item: $router.previewPoster) { poster in
                    PosterDetailView(poster: poster)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        store.reloadFromDisk()
                        store.pruneExpiredSessions(now: Date(), saveIfChanged: true)
                        PassEnforcementService.shared.markReturnedToPhonebia()
                        coordinator.handleSceneDidBecomeActive()
                        LearningRedirectService.shared.evaluateReturnOnActive(store: store)
                        consumePendingWidgetControlCommandIfPresent()
                        syncNightlyDarkroomReminder()
                    case .background:
                        PassEnforcementService.shared.markPhonebiaEnteredBackground()
                        coordinator.handleSceneDidEnterBackground()
                    default:
                        break
                    }
                }
                .onAppear {
                    applyCIPreviewScreenIfRequested()
                    consumePendingWidgetControlCommandIfPresent()
                }
                .task {
                    guard !ProcessInfo.processInfo.arguments.contains("--preview-screen") else {
                        return
                    }
                    _ = await NotificationService.shared.requestAuthorization()
                    let signatureInfo = store.signatureExpirationInfo()
                    NotificationService.shared.scheduleSideStoreResignReminder(
                        expirationDate: signatureInfo.expirationDate
                    )
                    syncNightlyDarkroomReminder()
                    await RemotePosterAtlasService.shared.refreshManifestIfNeeded()
                }
        }
    }

    @MainActor
    private func syncNightlyDarkroomReminder() {
        let now = Date()
        let key = PosterEngine.dayKey(for: now)
        let developedToday = store.state.cinemaArchive.posters.contains { $0.dayKey == key && !$0.isSeizedNG }
        let hasActivity = RuleEngine.todayFocusSessionCount(in: store.state, at: now) > 0
            || RuleEngine.todayBlockedCount(in: store.state, at: now) > 0
        NotificationService.shared.scheduleNightlyDarkroomReminder(
            enabled: store.state.alarmSettings.nightlyDarkroomReminderEnabled,
            hasActivityToday: hasActivity,
            alreadyDevelopedToday: developedToday,
            now: now
        )
    }

    @MainActor
    private func consumePendingWidgetControlCommandIfPresent() {
        guard let command = PendingControlCommand.consumeIfFresh() else { return }
        if command.action == "startFilming" {
            router.selectedTab = .studio
            if let existing = store.state.activeFocusSession, !existing.isExpired() {
                return
            }
            _ = store.startFilmingSession(title: "", durationMinutes: command.durationMinutes)
        }
    }

    @MainActor
    private func applyCIPreviewScreenIfRequested() {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--preview-screen"),
              idx + 1 < args.count else {
            return
        }
        let target = args[idx + 1].lowercased()
        switch target {
        case "home":
            router.selectedTab = .studio
        case "defense":
            router.selectedTab = .defense
        case "archive":
            store.seedPreviewArchiveIfEmptyForCIScreenshot()
            router.selectedTab = .archive
        case "profile":
            store.seedPreviewArchiveIfEmptyForCIScreenshot()
            router.selectedTab = .profile
        case "yearreview":
            store.seedPreviewArchiveIfEmptyForCIScreenshot()
            router.presentYearInReview = true
        case "poster":
            store.seedPreviewArchiveIfEmptyForCIScreenshot()
            router.selectedTab = .archive
            router.previewPoster = store.state.cinemaArchive.posters.first
        case "breach":
            coordinator.triggerTestCinemaBreach(level: 3)
        default:
            break
        }
    }
}
