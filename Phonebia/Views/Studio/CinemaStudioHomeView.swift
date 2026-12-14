import Combine
import SwiftUI

public struct CinemaStudioHomeView: View {
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var now = Date()

    @State private var sceneTitle: String = ""
    @State private var isEditingTitle: Bool = false
    @State private var selectedMinutes: Int = 25
    @State private var showCustomMinutes: Bool = false
    @State private var showStopEarlyAlert: Bool = false

    private let quickPresets = [15, 25, 45, 60]
    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    statusTelemetryStrip
                    leicaCameraHero
                    EditorialRule()
                    todayMetricsStrip
                    if !activePasses.isEmpty {
                        EditorialRule()
                        activePassesSection
                    }
                    EditorialRule()
                    FilmStripTimelineView(now: now)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 16)
            }
            .cinemaScrollEdgeSafe()
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("今日片場")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button("開啟會議靜音 · 1 小時") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.setMeetingSilentMode(minutes: 60, now: now)
                        }
                        Button("開啟會議靜音 · 2 小時") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.setMeetingSilentMode(minutes: 120, now: now)
                        }
                        Button("開啟會議靜音 · 4 小時") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.setMeetingSilentMode(minutes: 240, now: now)
                        }
                        if store.isMeetingSilentActive(at: now) {
                            Divider()
                            Button("立即結束會議靜音", role: .destructive) {
                                HapticAlarmEngine.shared.playHardwareClick()
                                store.setMeetingSilentMode(minutes: nil, now: now)
                            }
                        }
                    } label: {
                        Image(systemName: store.isMeetingSilentActive(at: now) ? "speaker.slash.fill" : "speaker.slash")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(store.isMeetingSilentActive(at: now) ? CinemaTheme.patinaGreen : CinemaTheme.ivoryInk.opacity(0.88))
                    }
                    .accessibilityLabel("會議靜音模式")

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.routeToSilentEmergencyPass(forAppID: nil)
                    } label: {
                        Image(systemName: "key")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.88))
                    }
                    .accessibilityLabel("無聲急事通道")

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentOnboardingWizard = true
                    } label: {
                        Image(systemName: store.hasAnyShortcutSetup ? "bolt.shield" : "bolt.slash")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(store.hasAnyShortcutSetup ? CinemaTheme.ivoryInk.opacity(0.88) : CinemaTheme.kodakGold)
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

    private var enabledAppsCount: Int {
        store.state.monitoredApps.filter(\.isEnabled).count
    }

    private var statusLEDColor: Color {
        if isFilming { return CinemaTheme.safelightRed }
        if systemTransition.isCurrentlyRestricted { return CinemaTheme.kodakGold }
        return CinemaTheme.patinaGreen
    }

    private var statusLabel: String {
        if isFilming { return "REC · 24 FPS" }
        if systemTransition.isCurrentlyRestricted { return "RESTRICTED · 排程戒嚴" }
        return "STANDBY · 開放時段"
    }

    private var defenseReadinessText: String {
        if !store.hasAnyShortcutSetup {
            return "\(enabledAppsCount) APPS · 待連動捷徑 ›"
        }
        if case .staleNeedsCheck(let days) = store.shortcutHealthStatus(now: now) {
            return "\(days)d 未收心跳 · 建議檢查 ›"
        }
        if isFilming {
            return "\(enabledAppsCount) APPS LOCKED"
        }
        return "\(enabledAppsCount) APPS ARMED"
    }

    // MARK: - Editorial Telemetry Header (No Toolbar Truncation, Truthful Readiness)

    private var statusTelemetryStrip: some View {
        let needsAttention: Bool = {
            if !store.hasAnyShortcutSetup { return true }
            if case .staleNeedsCheck = store.shortcutHealthStatus(now: now) { return true }
            return false
        }()

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                StatusLED(
                    color: statusLEDColor,
                    pulsing: isFilming || systemTransition.isCurrentlyRestricted,
                    size: 6
                )
                Text(statusLabel)
                    .font(CinemaTheme.eyebrow(10, weight: .semibold))
                    .foregroundStyle(isFilming ? CinemaTheme.safelightRed : CinemaTheme.ivoryInk.opacity(0.85))
                    .tracking(1.4)

                Spacer()

                if needsAttention {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentOnboardingWizard = true
                    } label: {
                        Text(defenseReadinessText)
                            .font(CinemaTheme.eyebrow(10, weight: .semibold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                            .tracking(1.0)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(defenseReadinessText)
                        .font(CinemaTheme.eyebrow(10, weight: .medium))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .tracking(1.2)
                }
            }
            EditorialRule()
        }
    }

    // MARK: - Leica Camera Focus Hero

    @ViewBuilder
    private var leicaCameraHero: some View {
        if let focus = activeFocus {
            filmingHeroView(focus)
        } else {
            standbyHeroView
        }
    }

    private var standbyHeroView: some View {
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text("ISO 400 · 35MM")
                    .font(CinemaTheme.eyebrow(10, weight: .medium))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .tracking(2.0)

                Text(String(format: "%02d:00", selectedMinutes))
                    .font(CinemaTheme.heroDisplay(92, weight: .light))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .contentTransition(.numericText())
            }
            .padding(.top, 6)

            precisionFocusRuler(progress: Double(selectedMinutes) / 180.0, activeColor: CinemaTheme.kodakGold)

            // Minimal duration strip (no bulky gray boxes)
            HStack(spacing: 0) {
                ForEach(quickPresets, id: \.self) { mins in
                    let selected = !showCustomMinutes && selectedMinutes == mins
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        withAnimation(.easeInOut(duration: 0.16)) {
                            showCustomMinutes = false
                            selectedMinutes = mins
                        }
                    } label: {
                        VStack(spacing: 5) {
                            Text("\(mins)m")
                                .font(CinemaTheme.numeric(14, weight: selected ? .bold : .regular))
                                .foregroundStyle(selected ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                            Circle()
                                .fill(selected ? CinemaTheme.kodakGold : Color.clear)
                                .frame(width: 4, height: 4)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    withAnimation(.easeInOut(duration: 0.16)) {
                        showCustomMinutes.toggle()
                    }
                } label: {
                    VStack(spacing: 5) {
                        Text("自訂")
                            .font(CinemaTheme.body(13, weight: showCustomMinutes ? .semibold : .regular))
                            .foregroundStyle(showCustomMinutes ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                        Circle()
                            .fill(showCustomMinutes ? CinemaTheme.kodakGold : Color.clear)
                            .frame(width: 4, height: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if showCustomMinutes {
                Stepper(value: $selectedMinutes, in: 5...180, step: 5) {
                    Text("自訂時長：\(selectedMinutes) 分鐘")
                        .font(CinemaTheme.body(14, weight: .medium))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(CinemaTheme.celluloidSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(CinemaTheme.hairline, lineWidth: 0.6)
                )
            }

            // Quiet single-line scene title trigger
            VStack(spacing: 6) {
                if isEditingTitle || !sceneTitle.isEmpty {
                    HStack(spacing: 8) {
                        Text("TAKE")
                            .font(CinemaTheme.eyebrow(10, weight: .semibold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                            .tracking(1.4)
                        TextField("為本場鏡頭命名（選填）", text: $sceneTitle)
                            .font(CinemaTheme.editorialSerif(16, weight: .medium))
                            .foregroundStyle(CinemaTheme.ivoryInk)
                            .submitLabel(.done)
                        if !sceneTitle.isEmpty {
                            Button {
                                sceneTitle = ""
                                isEditingTitle = false
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption2)
                                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                    EditorialRule(opacity: 0.22)
                } else {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        withAnimation(.easeInOut(duration: 0.16)) {
                            isEditingTitle = true
                        }
                    } label: {
                        Text("+ 為本場專注命名（例：讀內科）")
                            .font(CinemaTheme.body(13, weight: .regular))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)

            // Leica Tactile Circular Shutter Release
            VStack(spacing: 10) {
                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    _ = store.startFilmingSession(title: sceneTitle, durationMinutes: selectedMinutes, now: now)
                    sceneTitle = ""
                    isEditingTitle = false
                } label: {
                    ZStack {
                        Circle()
                            .strokeBorder(CinemaTheme.kodakGold.opacity(0.45), lineWidth: 1.2)
                            .frame(width: 78, height: 78)
                        Circle()
                            .fill(CinemaTheme.kodakGold)
                            .frame(width: 64, height: 64)
                            .shadow(color: CinemaTheme.kodakGold.opacity(0.28), radius: 14, y: 2)
                        Image(systemName: "camera.shutter.button.fill")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(CinemaTheme.cinemaObsidian)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("開始開拍 \(selectedMinutes) 分鐘")

                Text("ACTION · 按下快門開拍")
                    .font(CinemaTheme.eyebrow(10, weight: .semibold))
                    .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.78))
                    .tracking(1.6)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }

    private func filmingHeroView(_ focus: FocusTimerSession) -> some View {
        let remaining = focus.remainingSeconds(at: now)
        let progress = focus.progress(at: now)

        return VStack(spacing: 16) {
            Text(focus.title)
                .font(CinemaTheme.editorialSerif(24, weight: .bold))
                .foregroundStyle(CinemaTheme.ivoryInk)
                .multilineTextAlignment(.center)

            Text(formatTimecode(remaining))
                .font(CinemaTheme.heroDisplay(92, weight: .light))
                .foregroundStyle(CinemaTheme.kodakGold)
                .contentTransition(.numericText())

            precisionFocusRuler(progress: progress, activeColor: CinemaTheme.safelightRed)

            HStack {
                Text("已鎖定 \(enabledAppsCount) 個受控 APP")
                    .font(CinemaTheme.body(12, weight: .regular))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                Spacer()
                Text("\(Int(round(progress * 100)))% EXPOSED")
                    .font(CinemaTheme.eyebrow(10, weight: .bold))
                    .foregroundStyle(CinemaTheme.kodakGold)
                    .tracking(1.2)
            }

            Button {
                showStopEarlyAlert = true
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "stop.fill")
                        .font(.caption2)
                    Text("CUT · 提前喊卡")
                        .font(CinemaTheme.body(13, weight: .medium))
                }
                .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.82))
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(CinemaTheme.celluloidSurface)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(CinemaTheme.hairline, lineWidth: 0.7)
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    private func precisionFocusRuler(progress: Double, activeColor: Color) -> some View {
        Canvas { context, size in
            let ticks = 37
            let clamped = max(0.0, min(1.0, progress))
            for idx in 0..<ticks {
                let ratio = Double(idx) / Double(ticks - 1)
                let x = ratio * (size.width - 2) + 1
                let isMajor = idx % 6 == 0
                let tickHeight: CGFloat = isMajor ? 10 : 5
                let y = (size.height - tickHeight) / 2
                let rect = CGRect(x: x - 0.5, y: y, width: isMajor ? 1.2 : 0.8, height: tickHeight)
                let color: Color = ratio <= clamped
                    ? activeColor.opacity(isMajor ? 0.95 : 0.65)
                    : Color.white.opacity(isMajor ? 0.22 : 0.10)
                context.fill(Path(rect), with: .color(color))
            }
        }
        .frame(height: 14)
    }

    // MARK: - Borderless Today Metrics Strip

    private var todayMetricsStrip: some View {
        let focusMinutes = RuleEngine.todayFocusMinutes(in: store.state, at: now)
        let blockedCount = RuleEngine.todayBlockedCount(in: store.state, at: now)
        let enabledSites = store.state.blockedWebsites.filter(\.isEnabled).count

        return HStack(spacing: 0) {
            metricColumn(label: "今日有效鏡頭", value: "\(focusMinutes)m", accent: CinemaTheme.kodakGold)
            verticalRule
            metricColumn(label: "今日擊退衝動", value: "\(blockedCount) 次", accent: CinemaTheme.ivoryInk)
            verticalRule
            metricColumn(label: "受控 App / 網站", value: "\(enabledAppsCount) / \(enabledSites)", accent: CinemaTheme.ivoryInk)
        }
    }

    private var verticalRule: some View {
        Rectangle()
            .fill(CinemaTheme.hairline)
            .frame(width: 0.5, height: 34)
    }

    private func metricColumn(label: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(CinemaTheme.body(11, weight: .regular))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                .lineLimit(1)
            Text(value)
                .font(CinemaTheme.numeric(20, weight: .semibold))
                .foregroundStyle(accent)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }

    // MARK: - Active Passes (Quiet Editorial List)

    private var activePassesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("PASS", title: "有效無聲通行證")
            ForEach(activePasses) { pass in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pass.appName)
                            .font(CinemaTheme.body(15, weight: .semibold))
                            .foregroundStyle(CinemaTheme.ivoryInk)
                        Text("理由：\(pass.reason)")
                            .font(CinemaTheme.body(12, weight: .regular))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(formatTimecode(pass.remainingSeconds(at: now)))
                        .font(CinemaTheme.numeric(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.patinaGreen)

                    if let app = store.findApp(id: pass.appID), let url = app.launchURL {
                        Button("開啟") {
                            openURL(url)
                        }
                        .font(CinemaTheme.body(12, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(CinemaTheme.patinaGreen.opacity(0.16))
                        .foregroundStyle(CinemaTheme.patinaGreen)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                    }

                    Button("結束") {
                        HapticAlarmEngine.shared.playHardwareClick()
                        store.revokeEmergencyPass(id: pass.id)
                        PassEnforcementService.shared.disarm(forAppID: pass.appID)
                        NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
                    }
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(CinemaTheme.safelightRed.opacity(0.18))
                    .foregroundStyle(CinemaTheme.safelightRed)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .padding(.vertical, 6)
                EditorialRule()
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
