import Combine
import SwiftUI

public struct BreachAlarmOverlayView: View {
    public let session: ActiveBreachSession

    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared
    @State private var audio = AlarmAudioEngine.shared
    @State private var router = AppRouter.shared

    @State private var holdProgress: Double = 0.0
    @State private var isHolding: Bool = false
    @State private var slideOffset: CGFloat = 0.0

    private let ticker = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    public init(session: ActiveBreachSession) {
        self.session = session
    }

    public var body: some View {
        let settings = store.state.alarmSettings

        ZStack {
            themeBackground(settings.theme)

            VStack(spacing: 14) {
                topStatusBar(theme: settings.theme)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 16) {
                        themeMainBody(settings: settings)

                        OscilloscopeView(
                            level: audio.currentMeterLevel,
                            barCount: 30,
                            color: oscilloscopeColor(for: settings.theme),
                            active: coordinator.isAlarmSounding
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(settings.theme == .clinicalAudit ? 0.08 : 0.48))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        if coordinator.graceRemainingSeconds > 0.02 {
                            HStack(spacing: 8) {
                                Image(systemName: "waveform.badge.exclamationmark")
                                Text(String(format: "手滑緩衝 %.1fs — 立即退回主畫面可免除聲響", coordinator.graceRemainingSeconds))
                                    .font(IndustrialTheme.mono(11, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.black.opacity(0.68))
                            .clipShape(Capsule())
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .scrollBounceBehavior(.basedOnSize)

                dismissSection(style: settings.dismissStyle, theme: settings.theme)

                if !session.isTestPreview {
                    Button {
                        router.routeToEmergencyPassFromBreach(forAppID: session.app.id)
                    } label: {
                        Text("確實有急事？轉入嚴格審核（強制 ≥30 秒等待並記帳）")
                            .font(IndustrialTheme.mono(11, weight: .semibold))
                            .foregroundStyle(secondaryInk(for: settings.theme).opacity(0.82))
                            .multilineTextAlignment(.center)
                            .underline()
                    }
                    .padding(.bottom, 6)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .statusBarHidden(true)
        .onReceive(ticker) { _ in
            if isHolding {
                holdProgress = min(1.0, holdProgress + 0.05 / 2.0)
            }
        }
    }

    // MARK: - Theme Backgrounds

    @ViewBuilder
    private func themeBackground(_ theme: WarningTheme) -> some View {
        switch theme {
        case .clinicalAudit:
            ZStack {
                Color(red: 0.96, green: 0.96, blue: 0.94).ignoresSafeArea()
                VStack(spacing: 0) {
                    Rectangle().fill(IndustrialTheme.signalOrange).frame(height: 8)
                    Spacer()
                    Rectangle().fill(IndustrialTheme.signalOrange).frame(height: 8)
                }
                .ignoresSafeArea()
            }

        case .surveillance:
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    Color(red: 0.03, green: 0.06, blue: 0.05).ignoresSafeArea()
                    GeometryReader { geo in
                        Path { path in
                            var y: CGFloat = 0
                            while y < geo.size.height {
                                path.move(to: CGPoint(x: 0, y: y))
                                path.addLine(to: CGPoint(x: geo.size.width, y: y))
                                y += 6
                            }
                        }
                        .stroke(Color.green.opacity(0.06), lineWidth: 1)

                        let cx = geo.size.width / 2
                        let cy = geo.size.height / 2
                        Circle()
                            .stroke(Color.red.opacity(0.32 + 0.14 * sin(t * 2.0)), lineWidth: 1.5)
                            .frame(width: 240, height: 240)
                            .position(x: cx, y: cy - 30)
                    }
                    .ignoresSafeArea()
                }
            }

        case .tacticalStealth:
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 1.6)
                ZStack {
                    Color(red: 0.05, green: 0.05, blue: 0.07).ignoresSafeArea()
                    Circle()
                        .stroke(IndustrialTheme.signalOrange.opacity(0.20 + 0.22 * pulse), lineWidth: 2)
                        .frame(width: 310, height: 310)
                }
            }

        case .customMedia:
            ZStack {
                Color.black.ignoresSafeArea()
                if let media = resolveCustomMedia() {
                    AnimatedMediaView(item: media, contentMode: .scaleAspectFill)
                        .ignoresSafeArea()
                }
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.72),
                        Color.black.opacity(0.45),
                        Color.black.opacity(0.84)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }

        case .redAlert:
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                // Smooth breathing cadence (<= 2.2 rad/s), avoiding harsh rapid strobe
                let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 2.2)
                ZStack {
                    Color.black.ignoresSafeArea()
                    RadialGradient(
                        colors: [
                            IndustrialTheme.alertCrimson.opacity(0.45 + 0.30 * pulse),
                            Color.black
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 460
                    )
                    .ignoresSafeArea()

                    VStack {
                        HazardStripesView(primary: IndustrialTheme.signalOrange, secondary: .black)
                            .frame(height: 16)
                        Spacer()
                        HazardStripesView(primary: IndustrialTheme.signalOrange, secondary: .black)
                            .frame(height: 16)
                    }
                    .ignoresSafeArea()
                }
            }
        }
    }

    private func resolveCustomMedia() -> CustomMediaItem? {
        let items = store.state.customMedia
        if let sessionID = session.selectedMediaID,
           let match = items.first(where: { $0.id == sessionID }) {
            return match
        }
        if let id = store.state.alarmSettings.selectedCustomMediaID,
           let match = items.first(where: { $0.id == id }) {
            return match
        }
        return items.first
    }

    // MARK: - Top Status & Theme Body

    private func topStatusBar(theme: WarningTheme) -> some View {
        TimelineView(.periodic(from: session.startedAt, by: 1.0)) { timeline in
            let elapsed = max(0, Int(timeline.date.timeIntervalSince(session.startedAt)))
            HStack {
                HStack(spacing: 8) {
                    StatusLED(color: theme == .clinicalAudit ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange, pulsing: true, size: 9)
                    Text(theme == .surveillance ? "REC ● CAM-01" : "\(theme.shortCode) · INTERCEPT")
                        .font(IndustrialTheme.mono(12, weight: .bold))
                        .foregroundStyle(primaryInk(for: theme))
                }
                Spacer()
                Text(String(format: "T+%02d:%02d", elapsed / 60, elapsed % 60))
                    .font(IndustrialTheme.mono(14, weight: .bold))
                    .foregroundStyle(theme == .clinicalAudit ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange)
            }
            .padding(.top, 12)
        }
    }

    private func headlineFontSize(for text: String) -> CGFloat {
        let count = text.count
        if count <= 14 { return 28 }
        if count <= 26 { return 23 }
        if count <= 44 { return 19 }
        if count <= 68 { return 17 }
        return 15
    }

    private func themeMainBody(settings: AlarmSettings) -> some View {
        let theme = settings.theme
        let targetPrefix = session.app.urlScheme.hasPrefix("https://") || session.app.urlScheme.hasPrefix("http://")
            ? "目標網站"
            : "目標 APP"

        return VStack(spacing: 14) {
            if theme != .customMedia {
                ZStack {
                    Circle()
                        .fill(badgeBackground(for: theme))
                        .frame(width: 76, height: 76)
                    Image(systemName: theme == .clinicalAudit ? "eye.trianglebadge.exclamationmark" : "exclamationmark.triangle.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(theme == .clinicalAudit ? .white : IndustrialTheme.signalOrange)
                }
            }

            HStack(spacing: 8) {
                Text(session.warningBadge)
                    .font(IndustrialTheme.mono(11, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(IndustrialTheme.signalOrange)
                    .clipShape(Capsule())

                Text("\(targetPrefix)：\(session.app.name.uppercased())")
                    .font(IndustrialTheme.mono(12, weight: .bold))
                    .foregroundStyle(secondaryInk(for: theme))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Color.black.opacity(theme == .clinicalAudit ? 0.07 : 0.54))
            .clipShape(Capsule())

            VStack(spacing: 12) {
                Text(session.warningHeadline)
                    .font(IndustrialTheme.display(headlineFontSize(for: session.warningHeadline), weight: .black))
                    .foregroundStyle(primaryInk(for: theme))
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .lineSpacing(4)
                    .minimumScaleFactor(0.75)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(2)

                Text(settings.customSubheadline)
                    .font(.subheadline)
                    .foregroundStyle(secondaryInk(for: theme))
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .lineSpacing(3)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
            }
            .padding(theme == .customMedia ? 14 : 6)
            .frame(maxWidth: .infinity)
            .background(
                theme == .customMedia
                    ? AnyShapeStyle(Color.black.opacity(0.45))
                    : AnyShapeStyle(Color.clear)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack(spacing: 12) {
                Label(session.ruleTitle, systemImage: "clock.badge.exclamationmark")
                if audio.isHeadphoneConnected {
                    Label("耳機安全音量", systemImage: "headphones")
                }
            }
            .font(IndustrialTheme.mono(11, weight: .semibold))
            .foregroundStyle(secondaryInk(for: theme))
        }
    }

    // MARK: - Dismiss Controls

    @ViewBuilder
    private func dismissSection(style: DismissStyle, theme: WarningTheme) -> some View {
        switch style {
        case .instantConfirm:
            Button {
                confirmAndStop()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "speaker.slash.fill")
                    Text("我已清醒，確認關閉並停止警報")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TactileButtonStyle(
                fill: theme == .clinicalAudit ? Color.black : IndustrialTheme.signalOrange,
                foreground: .white
            ))

        case .holdTwoSeconds:
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(theme == .clinicalAudit ? Color.black.opacity(0.12) : Color.white.opacity(0.14))
                        .frame(height: 60)

                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(theme == .clinicalAudit ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange)
                            .frame(width: geo.size.width * holdProgress, height: 60)
                    }
                    .frame(height: 60)

                    HStack(spacing: 10) {
                        Image(systemName: isHolding ? "hand.tap.fill" : "speaker.slash.fill")
                        Text(isHolding ? "持續按住不放，即將停止警報..." : "長按 2 秒確認關閉並停止警報")
                            .font(IndustrialTheme.mono(13, weight: .bold))
                    }
                    .foregroundStyle(theme == .clinicalAudit && holdProgress < 0.3 ? .black : .white)
                }
                .contentShape(Rectangle())
                .onLongPressGesture(
                    minimumDuration: 2.0,
                    maximumDistance: 45,
                    pressing: { pressing in
                        isHolding = pressing
                        if !pressing { holdProgress = 0.0 }
                    },
                    perform: {
                        confirmAndStop()
                    }
                )
            }

        case .slideToConfirm:
            GeometryReader { geo in
                let trackWidth = geo.size.width
                let knobSize: CGFloat = 54
                let maxTravel = max(1, trackWidth - knobSize - 8)

                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(theme == .clinicalAudit ? Color.black.opacity(0.15) : Color.white.opacity(0.16))

                    Text("向右滑動到底，確認停止警報  >>>")
                        .font(IndustrialTheme.mono(12, weight: .bold))
                        .foregroundStyle(primaryInk(for: theme).opacity(0.75))
                        .frame(maxWidth: .infinity, alignment: .center)

                    Circle()
                        .fill(theme == .clinicalAudit ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange)
                        .frame(width: knobSize, height: knobSize)
                        .overlay {
                            Image(systemName: "chevron.right.2")
                                .font(.headline.bold())
                                .foregroundStyle(.white)
                        }
                        .offset(x: 4 + slideOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    slideOffset = max(0, min(maxTravel, value.translation.width))
                                }
                                .onEnded { _ in
                                    if slideOffset >= maxTravel * 0.85 {
                                        confirmAndStop()
                                    } else {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            slideOffset = 0
                                        }
                                    }
                                }
                        )
                }
            }
            .frame(height: 62)
        }
    }

    private func confirmAndStop() {
        HapticAlarmEngine.shared.playSuccessPulse()
        coordinator.dismissActiveBreach(outcome: .dismissed)
    }

    // MARK: - Theme Colors

    private func primaryInk(for theme: WarningTheme) -> Color {
        theme == .clinicalAudit ? .black : .white
    }

    private func secondaryInk(for theme: WarningTheme) -> Color {
        theme == .clinicalAudit ? Color.black.opacity(0.68) : Color.white.opacity(0.82)
    }

    private func badgeBackground(for theme: WarningTheme) -> Color {
        theme == .clinicalAudit ? IndustrialTheme.signalOrange : Color.white.opacity(0.12)
    }

    private func oscilloscopeColor(for theme: WarningTheme) -> Color {
        switch theme {
        case .clinicalAudit: return IndustrialTheme.signalOrange
        case .surveillance: return .green
        case .tacticalStealth, .customMedia, .redAlert: return IndustrialTheme.signalOrange
        }
    }
}

public struct CalmAftermathView: View {
    public let summary: BreachAftermath

    @State private var coordinator = AlarmCoordinator.shared
    @State private var router = AppRouter.shared

    public init(summary: BreachAftermath) {
        self.summary = summary
    }

    public var body: some View {
        ZStack {
            IndustrialTheme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(IndustrialTheme.safeEmerald.opacity(0.15))
                        .frame(width: 96, height: 96)
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(IndustrialTheme.safeEmerald)
                }

                VStack(spacing: 8) {
                    Text("IMPULSE NEUTRALIZED")
                        .font(IndustrialTheme.mono(12, weight: .bold))
                        .foregroundStyle(IndustrialTheme.safeEmerald)
                        .tracking(1.4)

                    Text("你成功擋下了第 \(summary.todayBlockedCount) 次滑手機衝動")
                        .font(IndustrialTheme.display(24, weight: .bold))
                        .foregroundStyle(IndustrialTheme.inkPrimary)
                        .multilineTextAlignment(.center)

                    Text("已成功避開「\(summary.app.name)」（耗時 \(summary.exposureSeconds) 秒）。現在可以直接鎖上螢幕，回去做原本要做的事。")
                        .font(.subheadline)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                        .multilineTextAlignment(.center)
                }

                Spacer()

                Button {
                    coordinator.clearAftermath()
                } label: {
                    Text("收起畫面，回歸專注")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.safeEmerald, foreground: .black))

                Button {
                    let appID = summary.app.id
                    coordinator.clearAftermath()
                    router.routeToEmergencyPassFromBreach(forAppID: appID)
                } label: {
                    Text("若確實有急事，轉入嚴格審核通道（強制 ≥30 秒等待）")
                        .font(IndustrialTheme.mono(12, weight: .semibold))
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                }
                .padding(.bottom, 12)
            }
            .padding(24)
        }
    }
}
