import Combine
import SwiftUI

public struct CinemaStudioHomeView: View {
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var now = Date()

    @State private var sceneTitle: String = ""
    @State private var selectedMinutes: Int = 25
    @State private var showCustomMinutes: Bool = false
    @State private var showStopEarlyAlert: Bool = false

    private let quickPresets = [15, 25, 45, 60]
    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    viewfinderCard
                    todayMetricsRow

                    if !activePasses.isEmpty {
                        activePassesSection
                    }

                    FilmStripTimelineView(now: now)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("今日片場")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 6) {
                        StatusLED(color: statusLEDColor, pulsing: isFilming || systemTransition.isCurrentlyRestricted, size: 7)
                        Text(statusBadgeText)
                            .font(CinemaTheme.mono(10, weight: .bold))
                            .foregroundStyle(CinemaTheme.ivoryInk)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.routeToSilentEmergencyPass(forAppID: nil)
                    } label: {
                        Image(systemName: "key.radiowaves.forward")
                            .foregroundStyle(IndustrialTheme.silentCyan)
                    }
                    .accessibilityLabel("無聲急事通道")

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentOnboardingWizard = true
                    } label: {
                        Image(systemName: store.hasAnyShortcutSetup ? "bolt.shield.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(store.hasAnyShortcutSetup ? CinemaTheme.kodakGold : CinemaTheme.hazardAmber)
                    }
                    .accessibilityLabel("捷徑精靈")
                }
            }
            .onAppear {
                selectedMinutes = store.state.cinemaProfile.defaultFilmingMinutes
            }
            .onReceive(timer) { tick in
                now = tick
            }
            .alert("確定提前喊卡？", isPresented: $showStopEarlyAlert) {
                Button("繼續拍攝", role: .cancel) {}
                Button("提前喊卡並解鎖", role: .destructive) {
                    HapticAlarmEngine.shared.playHardwareClick()
                    _ = store.stopFilmingSessionEarly(now: now)
                }
            } message: {
                Text("未滿 1 分鐘的鏡頭不會寫入今日底片；喊卡後將同步解除本次開拍專注鎖定。")
            }
        }
    }

    // MARK: - Derived State

    private var activeFocus: FocusTimerSession? {
        guard let focus = store.state.activeFocusSession, focus.targetEndAt > now else {
            return nil
        }
        return focus
    }

    private var isFilming: Bool {
        activeFocus != nil
    }

    private var systemTransition: (isCurrentlyRestricted: Bool, nextChangeDate: Date?, activeTitle: String?) {
        RuleEngine.nextRestrictionTransition(in: store.state, at: now)
    }

    private var activePasses: [EmergencyPass] {
        store.state.activePasses.filter { $0.isActive(at: now) }
    }

    private var statusLEDColor: Color {
        if isFilming { return CinemaTheme.safelightRed }
        if systemTransition.isCurrentlyRestricted { return CinemaTheme.kodakGold }
        return CinemaTheme.tealAccent
    }

    private var statusBadgeText: String {
        if isFilming { return "REC ● 開拍鎖定" }
        if systemTransition.isCurrentlyRestricted { return "排程戒嚴" }
        return "開放時段"
    }

    // MARK: - 35mm Leica Viewfinder

    private var viewfinderCard: some View {
        CelluloidCard(
            padding: 18,
            borderColor: isFilming ? CinemaTheme.kodakGold.opacity(0.6) : CinemaTheme.hairline
        ) {
            ZStack {
                ViewfinderCornerBrackets(
                    color: isFilming ? CinemaTheme.kodakGold : CinemaTheme.kodakGold.opacity(0.45),
                    length: 20,
                    lineWidth: 1.8
                )

                VStack(spacing: 16) {
                    // Viewfinder Top Telemetry
                    HStack {
                        HStack(spacing: 6) {
                            StatusLED(
                                color: isFilming ? CinemaTheme.safelightRed : CinemaTheme.kodakGold,
                                pulsing: isFilming,
                                size: 7
                            )
                            Text(isFilming ? "REC ● 24 FPS" : "STANDBY · 35MM")
                                .font(CinemaTheme.mono(11, weight: .bold))
                                .foregroundStyle(isFilming ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                        }
                        Spacer()
                        Text("ISO 400 · \(store.state.monitoredApps.filter(\.isEnabled).count) LOCKED")
                            .font(CinemaTheme.mono(10, weight: .medium))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }

                    if let focus = activeFocus {
                        filmingActiveBody(focus)
                    } else {
                        filmingStandbyBody
                    }
                }
                .padding(10)
            }
        }
    }

    private var filmingStandbyBody: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text("準備開拍下一個專注鏡頭")
                    .font(CinemaTheme.serif(20, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .multilineTextAlignment(.center)
                Text("按下 ACTION 將自動鎖定高危成癮 App，直到本場次殺青。")
                    .font(.caption)
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .multilineTextAlignment(.center)
            }

            TextField("場次片名（選填，如：讀內科、寫報告）", text: $sceneTitle)
                .font(CinemaTheme.rounded(14, weight: .medium))
                .padding(11)
                .background(CinemaTheme.elevatedReel)
                .foregroundStyle(CinemaTheme.ivoryInk)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(CinemaTheme.hairline, lineWidth: 1)
                )

            // Quick duration presets
            HStack(spacing: 8) {
                ForEach(quickPresets, id: \.self) { mins in
                    let selected = !showCustomMinutes && selectedMinutes == mins
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showCustomMinutes = false
                        selectedMinutes = mins
                    } label: {
                        Text("\(mins)m")
                            .font(CinemaTheme.mono(13, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(selected ? CinemaTheme.kodakGold : CinemaTheme.elevatedReel)
                            .foregroundStyle(selected ? CinemaTheme.cinemaObsidian : CinemaTheme.ivoryInk)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    showCustomMinutes.toggle()
                } label: {
                    Text("自訂")
                        .font(CinemaTheme.mono(12, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(showCustomMinutes ? CinemaTheme.kodakGold : CinemaTheme.elevatedReel)
                        .foregroundStyle(showCustomMinutes ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if showCustomMinutes {
                Stepper(value: $selectedMinutes, in: 5...180, step: 5) {
                    Text("自訂開拍時長：\(selectedMinutes) 分鐘")
                        .font(CinemaTheme.mono(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }
                .padding(10)
                .background(CinemaTheme.elevatedReel)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button {
                HapticAlarmEngine.shared.playSuccessPulse()
                _ = store.startFilmingSession(title: sceneTitle, durationMinutes: selectedMinutes, now: now)
                sceneTitle = ""
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "film.fill")
                    Text("ACTION · 開始開拍（\(selectedMinutes) 分鐘）")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle())
        }
    }

    private func filmingActiveBody(_ focus: FocusTimerSession) -> some View {
        let remaining = focus.remainingSeconds(at: now)
        let progress = focus.progress(at: now)
        let enabledAppsCount = store.state.monitoredApps.filter(\.isEnabled).count

        return VStack(spacing: 14) {
            Text(focus.title)
                .font(CinemaTheme.serif(22, weight: .bold))
                .foregroundStyle(CinemaTheme.ivoryInk)
                .multilineTextAlignment(.center)

            Text(formatTimecode(remaining))
                .font(CinemaTheme.mono(44, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .monospacedDigit()
                .contentTransition(.numericText())

            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(CinemaTheme.elevatedReel)
                            .frame(height: 8)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(CinemaTheme.kodakGold)
                            .frame(width: max(8, geo.size.width * progress), height: 8)
                    }
                }
                .frame(height: 8)

                HStack {
                    Text("已鎖定 \(enabledAppsCount) 個受控 App")
                        .font(CinemaTheme.mono(10))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    Spacer()
                    Text("\(Int(round(progress * 100)))% EXPOSED")
                        .font(CinemaTheme.mono(10, weight: .bold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }
            }

            Button {
                showStopEarlyAlert = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "stop.circle.fill")
                    Text("CUT · 提前喊卡")
                }
                .font(CinemaTheme.mono(12, weight: .bold))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(CinemaTheme.elevatedReel)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Today Metrics & Active Passes

    private var todayMetricsRow: some View {
        let focusMinutes = RuleEngine.todayFocusMinutes(in: store.state, at: now)
        let blockedCount = RuleEngine.todayBlockedCount(in: store.state, at: now)
        let enabledApps = store.state.monitoredApps.filter(\.isEnabled).count
        let enabledSites = store.state.blockedWebsites.filter(\.isEnabled).count

        return HStack(spacing: 10) {
            metricCell(label: "今日有效鏡頭", value: "\(focusMinutes)m", accent: CinemaTheme.kodakGold)
            metricCell(label: "今日擊退衝動", value: "\(blockedCount) 次", accent: CinemaTheme.orangeAccent)
            metricCell(label: "App / 網站", value: "\(enabledApps) / \(enabledSites)", accent: CinemaTheme.ivoryInk)
        }
    }

    private func metricCell(label: String, value: String, accent: Color) -> some View {
        CelluloidCard(padding: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(CinemaTheme.mono(10, weight: .medium))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                Text(value)
                    .font(CinemaTheme.mono(18, weight: .bold))
                    .foregroundStyle(accent)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var activePassesSection: some View {
        CelluloidCard(borderColor: IndustrialTheme.silentCyan.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 10) {
                ReelSectionHeader("PASS", title: "有效無聲通行證")
                ForEach(activePasses) { pass in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pass.appName)
                                .font(CinemaTheme.rounded(15, weight: .bold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text("理由：\(pass.reason)")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(formatTimecode(pass.remainingSeconds(at: now)))
                            .font(CinemaTheme.mono(13, weight: .bold))
                            .foregroundStyle(IndustrialTheme.silentCyan)
                            .monospacedDigit()

                        if let app = store.findApp(id: pass.appID), let url = app.launchURL {
                            Button("開啟") {
                                openURL(url)
                            }
                            .font(CinemaTheme.mono(11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(IndustrialTheme.silentCyan.opacity(0.18))
                            .foregroundStyle(IndustrialTheme.silentCyan)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        Button("結束") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.revokeEmergencyPass(id: pass.id)
                            PassEnforcementService.shared.disarm(forAppID: pass.appID)
                            NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
                        }
                        .font(CinemaTheme.mono(11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(CinemaTheme.safelightRed.opacity(0.2))
                        .foregroundStyle(CinemaTheme.safelightRed)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .padding(10)
                    .background(CinemaTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private func formatTimecode(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3600
        let mins = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, mins, secs)
        }
        return String(format: "%02d:%02d", mins, secs)
    }
}
