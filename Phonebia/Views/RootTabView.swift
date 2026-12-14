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

                FilmArchiveInsightsView()
                    .tag(RootTab.archive)
                    .tabItem {
                        Label(RootTab.archive.title, systemImage: RootTab.archive.symbolName)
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
                Text("REC ● 24 FPS · \(focus.title)")
                    .font(CinemaTheme.mono(11, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .lineLimit(1)
                Spacer()
                Text(formatRemaining(focus.remainingSeconds(at: now)))
                    .font(CinemaTheme.mono(12, weight: .bold))
                    .foregroundStyle(CinemaTheme.kodakGold)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(CinemaTheme.celluloidSurface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(CinemaTheme.kodakGold.opacity(0.35)).frame(height: 1)
            }
        } else if let ql = store.state.quickLock, ql.endsAt > now {
            HStack(spacing: 10) {
                StatusLED(color: .white, pulsing: true, size: 7)
                Text("QUICK LOCK · 專注鎖定中")
                    .font(CinemaTheme.mono(11, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(formatRemaining(ql.remainingSeconds(at: now)))
                    .font(CinemaTheme.mono(12, weight: .bold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(CinemaTheme.orangeAccent)
        } else if let firstPass = store.state.activePasses.first(where: { $0.isActive(at: now) }) {
            HStack(spacing: 10) {
                StatusLED(color: IndustrialTheme.silentCyan, pulsing: true, size: 7)
                Text("無聲通行證 · \(firstPass.appName)")
                    .font(CinemaTheme.mono(11, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                Spacer()
                Text("剩餘 \(formatRemaining(firstPass.remainingSeconds(at: now)))")
                    .font(CinemaTheme.mono(11, weight: .bold))
                    .foregroundStyle(IndustrialTheme.silentCyan)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(CinemaTheme.elevatedReel)
            .overlay(alignment: .bottom) {
                Rectangle().fill(IndustrialTheme.silentCyan.opacity(0.45)).frame(height: 1)
            }
        }
    }

    private func formatRemaining(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}
