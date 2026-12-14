import Combine
import SwiftUI

public struct RootTabView: View {
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var now = Date()

    private let ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            activeSystemBanner

            TabView(selection: $router.selectedTab) {
                CinemaStudioHomeView()
                    .tag(RootTab.studio)
                    .tabItem {
                        Label(RootTab.studio.title, systemImage: RootTab.studio.symbolName)
                    }

                DefenseStudioView()
                    .tag(RootTab.defense)
                    .tabItem {
                        Label(RootTab.defense.title, systemImage: RootTab.defense.symbolName)
                    }

                FestivalGalleryView()
                    .tag(RootTab.archive)
                    .tabItem {
                        Label(RootTab.archive.title, systemImage: RootTab.archive.symbolName)
                    }

                PersonalProfileInsightsView()
                    .tag(RootTab.profile)
                    .tabItem {
                        Label(RootTab.profile.title, systemImage: RootTab.profile.symbolName)
                    }
            }
        }
        .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
        .onReceive(ticker) { tick in
            now = tick
            store.pruneExpiredSessions(now: tick, saveIfChanged: true)
        }
    }

    @ViewBuilder
    private var activeSystemBanner: some View {
        if let focus = store.state.activeFocusSession, focus.targetEndAt > now {
            HStack(spacing: 10) {
                StatusLED(color: CinemaTheme.safelightRed, pulsing: true, size: 7)
                Text("REC · \(focus.title)")
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .lineLimit(1)
                Spacer()
                Text(formatRemaining(focus.remainingSeconds(at: now)))
                    .font(CinemaTheme.numeric(13, weight: .bold))
                    .foregroundStyle(CinemaTheme.kodakGold)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(CinemaTheme.celluloidSurface)
            .overlay(alignment: .bottom) {
                EditorialRule(opacity: 0.25)
            }
        } else if let ql = store.state.quickLock, ql.endsAt > now {
            HStack(spacing: 10) {
                StatusLED(color: CinemaTheme.kodakGold, pulsing: true, size: 7)
                Text("QUICK LOCK · 專注鎖定中")
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                Spacer()
                Text(formatRemaining(ql.remainingSeconds(at: now)))
                    .font(CinemaTheme.numeric(13, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(CinemaTheme.kodakGold)
        } else if let firstPass = store.state.activePasses.first(where: { $0.isActive(at: now) }) {
            HStack(spacing: 10) {
                StatusLED(color: CinemaTheme.patinaGreen, pulsing: true, size: 7)
                Text("無聲通行證 · \(firstPass.appName)")
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                Spacer()
                Text("剩餘 \(formatRemaining(firstPass.remainingSeconds(at: now)))")
                    .font(CinemaTheme.numeric(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.patinaGreen)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(CinemaTheme.elevatedReel)
            .overlay(alignment: .bottom) {
                Rectangle().fill(CinemaTheme.patinaGreen.opacity(0.45)).frame(height: 0.5)
            }
        } else if store.isMeetingSilentActive(at: now) {
            HStack(spacing: 10) {
                StatusLED(color: CinemaTheme.patinaGreen, pulsing: false, size: 7)
                Text("會議靜音 · 僅強震動")
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .lineLimit(1)
                Spacer()
                Text(formatRemaining(store.meetingSilentRemainingSeconds(at: now)))
                    .font(CinemaTheme.numeric(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.patinaGreen)
                Button("結束") {
                    HapticAlarmEngine.shared.playHardwareClick()
                    store.setMeetingSilentMode(minutes: nil, now: now)
                }
                .font(CinemaTheme.body(11, weight: .semibold))
                .foregroundStyle(CinemaTheme.cinemaObsidian)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(CinemaTheme.patinaGreen)
                .clipShape(Capsule())
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .background(CinemaTheme.elevatedReel)
            .overlay(alignment: .bottom) {
                Rectangle().fill(CinemaTheme.patinaGreen.opacity(0.45)).frame(height: 0.5)
            }
        }
    }

    private func formatRemaining(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}
