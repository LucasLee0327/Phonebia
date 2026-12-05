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
                MonitorDashboardView()
                    .tag(RootTab.monitor)
                    .tabItem {
                        Label(RootTab.monitor.title, systemImage: RootTab.monitor.symbolName)
                    }

                RulesView()
                    .tag(RootTab.rules)
                    .tabItem {
                        Label(RootTab.rules.title, systemImage: RootTab.rules.symbolName)
                    }

                EmergencyPassView()
                    .tag(RootTab.emergency)
                    .tabItem {
                        Label(RootTab.emergency.title, systemImage: RootTab.emergency.symbolName)
                    }

                AlarmStudioView()
                    .tag(RootTab.studio)
                    .tabItem {
                        Label(RootTab.studio.title, systemImage: RootTab.studio.symbolName)
                    }

                InsightsView()
                    .tag(RootTab.insights)
                    .tabItem {
                        Label(RootTab.insights.title, systemImage: RootTab.insights.symbolName)
                    }
            }
        }
        .background(IndustrialTheme.background.ignoresSafeArea())
        .onReceive(ticker) { tick in
            now = tick
            store.pruneExpiredSessions(now: tick, saveIfChanged: true)
        }
    }

    @ViewBuilder
    private var activeSystemBanner: some View {
        if let ql = store.state.quickLock, ql.endsAt > now {
            HStack(spacing: 10) {
                StatusLED(color: .white, pulsing: true, size: 7)
                Text("QUICK LOCK · 專注鎖定中")
                    .font(IndustrialTheme.mono(11, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(formatRemaining(ql.remainingSeconds(at: now)))
                    .font(IndustrialTheme.mono(12, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(IndustrialTheme.signalOrange)
        } else if let firstPass = store.state.activePasses.first(where: { $0.isActive(at: now) }) {
            HStack(spacing: 10) {
                StatusLED(color: IndustrialTheme.silentCyan, pulsing: true, size: 7)
                Text("無聲通行證 · \(firstPass.appName)")
                    .font(IndustrialTheme.mono(11, weight: .bold))
                    .foregroundStyle(IndustrialTheme.inkPrimary)
                Spacer()
                Text("剩餘 \(formatRemaining(firstPass.remainingSeconds(at: now)))")
                    .font(IndustrialTheme.mono(11, weight: .bold))
                    .foregroundStyle(IndustrialTheme.silentCyan)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(IndustrialTheme.elevatedSurface)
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
