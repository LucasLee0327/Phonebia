import Combine
import SwiftUI

public struct CinemaBreachOverlayView: View {
    public let session: ActiveBreachSession

    private enum L2UnlockTab: String, CaseIterable, Identifiable {
        case grounding = "30s 著陸"
        case declare = "宣告意圖"
        case study = "改去讀書"

        var id: String { rawValue }
    }

    private enum L3RedeemTab: String, CaseIterable, Identifiable {
        case flashcards = "閃卡 3 題"
        case phrase = "承諾句"
        case study = "改去讀書"

        var id: String { rawValue }
    }

    private static let redemptionPhrases: [String] = [
        "我選擇把這一刻留給真正重要的作品",
        "放下這隻大拇指我才能拍完今天的鏡頭",
        "我不是被演算法導演的臨時演員"
    ]

    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared
    @State private var audio = AlarmAudioEngine.shared
    @State private var router = AppRouter.shared

    @State private var now = Date()
    @State private var showBreathing = false
    @State private var l2UnlockTab: L2UnlockTab = .grounding
    @State private var l3RedeemTab: L3RedeemTab = .flashcards
    @State private var declaredIntent: String = ""
    @State private var typedRedemption: String = ""
    @State private var requiredPhrase: String = redemptionPhrases[0]
    @State private var l4LifelineRemaining: Int = 180
    @State private var l4SlideOffset: CGFloat = 0
    @State private var showQRScanner: Bool = false

    private let ticker = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
    @State private var lastSecondTick = Date()

    public init(session: ActiveBreachSession) {
        self.session = session
    }

    private var level: Int {
        max(0, min(4, session.escalationLevel))
    }

    public var body: some View {
        let settings = store.state.alarmSettings

        ZStack {
            backgroundLayer(settings: settings)

            VStack(spacing: 14) {
                topTelemetryBar

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        if level >= 2 && settings.showTabloidHeadlines {
                            darkroomTabloidEditionStrip
                        }

                        filmViewportWithSeparatedBurn

                        if level >= 2 && coordinator.graceRemainingSeconds > 0.02 {
                            detonationCountdownBar
                        } else if level <= 1 && coordinator.graceRemainingSeconds > 0.02 {
                            graceBufferBanner
                        }

                        if level >= 2 && (coordinator.isAlarmSounding || coordinator.isAudioMutedForTask || session.detonationMode.statusReason != nil) {
                            detonationStatusStrip
                        }

                        EditorialRule(opacity: 0.16)

                        unlockControlsSection
                    }
                    .padding(.vertical, 6)
                }
                .scrollBounceBehavior(.basedOnSize)

                if !session.isTestPreview {
                    Button {
                        router.routeToEmergencyPassFromBreach(forAppID: session.app.id)
                    } label: {
                        Text("確實有急事？轉入嚴格審核（強制 ≥30 秒等待並記帳）")
                            .font(CinemaTheme.body(12, weight: .medium))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .multilineTextAlignment(.center)
                            .underline()
                    }
                    .padding(.bottom, 6)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .statusBarHidden(true)
        .onAppear {
            requiredPhrase = Self.redemptionPhrases[session.takeNumber % Self.redemptionPhrases.count]
            lastSecondTick = Date()
            let hasCards = store.state.flashcardDecks.contains { !$0.cards.isEmpty }
            l3RedeemTab = hasCards ? .flashcards : .phrase
        }
        .sheet(isPresented: $showQRScanner) {
            QRCodeScannerView(expectedPayload: store.state.qrKeyConfig.qrPayload) {
                coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "qrKey")
            }
        }
        .onReceive(ticker) { tick in
            now = tick
            if tick.timeIntervalSince(lastSecondTick) >= 1.0 {
                lastSecondTick = tick
                if level >= 4 && l4LifelineRemaining > 0 {
                    l4LifelineRemaining -= 1
                }
            }
        }
    }

    // MARK: - Background & Top Telemetry

    @ViewBuilder
    private func backgroundLayer(settings: AlarmSettings) -> some View {
        ZStack {
            CinemaTheme.cinemaObsidian.ignoresSafeArea()

            // Ambient darkroom safelight wash on L3+ or unlocked extreme red wash
            if level >= 3 || (settings.extremeRedWashEnabled && settings.extremeModeUnlocked && level >= 2) {
                let washOpacity = (settings.extremeRedWashEnabled && settings.extremeModeUnlocked) ? 0.28 : 0.18
                RadialGradient(
                    colors: [CinemaTheme.safelightRed.opacity(washOpacity), Color.clear],
                    center: .top,
                    startRadius: 20,
                    endRadius: 460
                )
                .ignoresSafeArea()
            }

            if settings.customBackdropEnabled, let media = resolveCustomMedia() {
                AnimatedMediaView(item: media, contentMode: .scaleAspectFill)
                    .ignoresSafeArea()
                    .opacity(settings.customMediaOpacity)
            }

            if !reduceMotion && level >= 2 && session.detonationMode.isSilentHapticOnly {
                TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
                    let wave = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 3.5)
                    RoundedRectangle(cornerRadius: 0)
                        .strokeBorder(CinemaTheme.safelightRed.opacity(0.18 + 0.40 * wave), lineWidth: 3)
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

    private var topTelemetryBar: some View {
        let elapsed = max(0, Int(now.timeIntervalSince(session.startedAt)))
        return VStack(spacing: 8) {
            HStack {
                HStack(spacing: 8) {
                    StatusLED(
                        color: level >= 2 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold,
                        pulsing: true,
                        size: 7
                    )
                    Text("L\(level) · TAKE \(session.takeNumber)")
                        .font(CinemaTheme.eyebrow(11, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .tracking(1.3)
                }

                Spacer()

                if level >= 2 && (coordinator.isAlarmSounding || coordinator.graceRemainingSeconds > 0.02) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        coordinator.silenceAlarmForActiveTask()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "speaker.slash.fill")
                                .font(.caption2)
                            Text("先靜音")
                                .font(CinemaTheme.body(11, weight: .semibold))
                        }
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(CinemaTheme.celluloidSurface)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(CinemaTheme.hairline, lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                }

                Text(String(format: "CUT+%02d:%02d", elapsed / 60, elapsed % 60))
                    .font(CinemaTheme.numeric(12, weight: .semibold))
                    .foregroundStyle(level >= 2 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)

                if session.isTestPreview {
                    Button("結束預覽") {
                        coordinator.dismissActiveBreach(outcome: .abortedInGraceWindow)
                    }
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(CinemaTheme.kodakGold)
                    .clipShape(Capsule())
                }
            }
            EditorialRule(opacity: 0.16)
        }
        .padding(.top, 6)
    }

    /// Understated darkroom newspaper tabloid column (no construction hazard tape)
    private var darkroomTabloidEditionStrip: some View {
        let headline = EscalationEngine.gossipHeadline(
            appName: session.app.name,
            focusTitle: session.activeFocusTitle,
            weeklyAppBreaches: session.weeklyAppBreachCount
        )
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("EXTRA · 片場娛樂速報")
                    .font(CinemaTheme.eyebrow(9, weight: .bold))
                    .foregroundStyle(CinemaTheme.safelightRed)
                    .tracking(1.4)
                Spacer()
                Text(session.app.name.uppercased())
                    .font(CinemaTheme.eyebrow(9, weight: .semibold))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            }
            Text(headline)
                .font(CinemaTheme.editorialSerif(14, weight: .medium))
                .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.92))
                .lineSpacing(3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CinemaTheme.safelightRed.opacity(0.09))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(CinemaTheme.safelightRed)
                .frame(width: 2.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    // MARK: - P0 Fix: Separated Film Burn Viewport (Never Obscures Copy)

    private var filmViewportWithSeparatedBurn: some View {
        let soberPct = Int(round(RuleEngine.todaySoberRatio(in: store.state, at: now) * 100))

        return VStack(alignment: .leading, spacing: 14) {
            if level >= 3 {
                // Dedicated celluloid strip viewport where FilmBurn destroys ONLY the film artwork
                ZStack(alignment: .topTrailing) {
                    TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 : 1.0 / 30.0)) { timeline in
                        let elapsedFloat = reduceMotion ? 2.8 : Float(max(0.0, timeline.date.timeIntervalSince(session.startedAt)))
                        GeometryReader { geo in
                            celluloidStillGraphic
                                .frame(width: geo.size.width, height: geo.size.height)
                                .layerEffect(
                                    ShaderLibrary.filmBurn(
                                        .float2(Float(geo.size.width), Float(geo.size.height)),
                                        .float(elapsedFloat),
                                        .float(0.92)
                                    ),
                                    maxSampleOffset: CGSize(width: 12, height: 12)
                                )
                        }
                    }
                    .frame(height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(CinemaTheme.safelightRed.opacity(0.45), lineWidth: 0.7)
                    )

                    Text("NG 待補拍")
                        .font(CinemaTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(CinemaTheme.safelightRed)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .padding(10)
                }
            }

            // Always-crisp headline BELOW the burn viewport (100% legible)
            VStack(alignment: .leading, spacing: 6) {
                Text(headlineText)
                    .font(CinemaTheme.editorialSerif(23, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .lineSpacing(4)

                if level >= 3 && !session.warningHeadline.isEmpty {
                    Text("「\(session.warningHeadline)」")
                        .font(CinemaTheme.editorialSerif(15, weight: .medium))
                        .foregroundStyle(CinemaTheme.kodakGold)
                        .lineSpacing(3)
                        .padding(.vertical, 2)
                }

                Text("規則：\(session.ruleTitle) · 今日清醒佔比 \(soberPct)% · 目標 \(session.app.name)")
                    .font(CinemaTheme.body(12, weight: .regular))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            }
        }
    }

    private var headlineText: String {
        if level <= 1 {
            return "TAKE \(session.takeNumber) — 這顆鏡頭又 NG 了？"
        } else if level == 2 {
            return session.warningHeadline
        } else if level == 4 {
            return "L4 最高規格：膠捲鎖死等待實體鑰匙"
        } else {
            return "底片燒熔，今晚海報已被蓋上 NG 封條"
        }
    }

    private var celluloidStillGraphic: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.16, green: 0.11, blue: 0.08),
                    Color(red: 0.07, green: 0.06, blue: 0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                SprocketRailView(holeColor: .black, railColor: Color(white: 0.12))
                Spacer()
                HStack {
                    Text("KODAK 5219 · 500T")
                        .font(CinemaTheme.eyebrow(9, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold.opacity(0.65))
                    Spacer()
                    Text("FRAME #\(String(format: "%02d", session.takeNumber))A")
                        .font(CinemaTheme.eyebrow(9, weight: .medium))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary.opacity(0.65))
                }
                .padding(.horizontal, 14)
                Spacer()
                SprocketRailView(holeColor: .black, railColor: Color(white: 0.12))
            }
        }
    }

    private var graceBufferBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "hand.raised")
                .font(.caption)
            Text(String(format: "手滑緩衝 %.1fs — 立即退回主畫面免記帳", coordinator.graceRemainingSeconds))
                .font(CinemaTheme.body(12, weight: .semibold))
        }
        .foregroundStyle(CinemaTheme.kodakGold)
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(CinemaTheme.kodakGold.opacity(0.35), lineWidth: 0.6))
    }

    private var detonationCountdownBar: some View {
        let remaining = coordinator.graceRemainingSeconds
        let countDigit = max(1, Int(ceil(remaining * 1.5)))
        let progress = max(0.0, min(1.0, 1.0 - remaining / 2.0))

        return VStack(spacing: 8) {
            HStack {
                Text("社死引爆倒數（退回桌面可中止）")
                    .font(CinemaTheme.body(12, weight: .semibold))
                    .foregroundStyle(CinemaTheme.safelightRed)
                Spacer()
                Text("\(countDigit) → 0")
                    .font(CinemaTheme.numeric(16, weight: .bold))
                    .foregroundStyle(CinemaTheme.safelightRed)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(CinemaTheme.celluloidSurface)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(CinemaTheme.safelightRed)
                        .frame(width: max(8, geo.size.width * progress), height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(12)
        .background(CinemaTheme.safelightRed.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CinemaTheme.safelightRed.opacity(0.45), lineWidth: 0.6))
    }

    private var detonationStatusStrip: some View {
        HStack(spacing: 10) {
            if coordinator.isAudioMutedForTask {
                Image(systemName: "speaker.slash.fill")
                    .foregroundStyle(CinemaTheme.patinaGreen)
                Text("已靜音 · 畫面維持鎖定，請完成下方冷靜步驟")
                    .font(CinemaTheme.body(12, weight: .medium))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                Spacer()
            } else if let reason = session.detonationMode.statusReason {
                Image(systemName: "iphone.radiowaves.left.and.right")
                    .foregroundStyle(CinemaTheme.kodakGold)
                Text(reason)
                    .font(CinemaTheme.body(12, weight: .medium))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                Spacer()
            } else if coordinator.isAlarmSounding {
                OscilloscopeView(
                    level: audio.currentMeterLevel,
                    barCount: 24,
                    color: CinemaTheme.safelightRed,
                    active: true
                )
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func silenceIfAutoMuteEnabled() {
        guard store.state.alarmSettings.autoSilenceOnEngagement else { return }
        if coordinator.isAlarmSounding || coordinator.graceRemainingSeconds > 0.02 {
            coordinator.silenceAlarmForActiveTask()
        }
    }

    // MARK: - Level-Specific Unlock Controls

    @ViewBuilder
    private var unlockControlsSection: some View {
        switch level {
        case 0, 1:
            l1Controls
        case 2:
            l2Controls
        case 3:
            l3RedemptionControls
        default:
            l4LockedControls
        }
    }

    private var l1Controls: some View {
        VStack(spacing: 12) {
            if showBreathing {
                BreathingExerciseView(durationSeconds: 10) {
                    coordinator.dismissActiveBreach(outcome: .dismissed, unlockMethod: "breathing10s")
                }
            } else {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    showBreathing = true
                } label: {
                    Label("先做 10 秒方塊呼吸再決定", systemImage: "wind")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(
                    fill: CinemaTheme.celluloidSurface,
                    foreground: CinemaTheme.ivoryInk
                ))
            }

            studyRedirectRow(isRedemption: false)

            Button {
                HapticAlarmEngine.shared.playSuccessPulse()
                coordinator.dismissActiveBreach(outcome: .dismissed, unlockMethod: "quickDismiss")
            } label: {
                Text("放下手機，結束這顆 NG 鏡頭")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle())
        }
    }

    private var l2Controls: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialUnderlineTabs(
                items: L2UnlockTab.allCases,
                selection: $l2UnlockTab,
                accentColor: CinemaTheme.safelightRed
            )

            switch l2UnlockTab {
            case .grounding:
                GroundingExerciseView(
                    durationSeconds: 30,
                    onUserEngaged: { silenceIfAutoMuteEnabled() }
                ) {
                    coordinator.dismissActiveBreach(outcome: .dismissed, unlockMethod: "grounding30s")
                }
            case .declare:
                VStack(alignment: .leading, spacing: 12) {
                    Text("在心裡明確寫下你現在要回去做的事（至少 4 字）：")
                        .font(CinemaTheme.body(13))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    TextField("例如：回去把藥理學講義讀完", text: $declaredIntent)
                        .font(CinemaTheme.body(15))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .padding(12)
                        .background(CinemaTheme.celluloidSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(CinemaTheme.hairline, lineWidth: 0.7))
                        .onChange(of: declaredIntent) { _, newValue in
                            if !newValue.isEmpty {
                                silenceIfAutoMuteEnabled()
                            }
                        }

                    let valid = declaredIntent.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4
                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        coordinator.dismissActiveBreach(outcome: .dismissed, unlockMethod: "declareIntent")
                    } label: {
                        Text("確認宣告，回到原本片場")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle(
                        fill: valid ? CinemaTheme.kodakGold : CinemaTheme.celluloidSurface,
                        foreground: valid ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary
                    ))
                    .disabled(!valid)
                }
            case .study:
                studyRedirectRow(isRedemption: false)
            }
        }
    }

    private var l3RedemptionControls: some View {
        let hasCards = store.state.flashcardDecks.contains { !$0.cards.isEmpty }
        let matches = typedRedemption.trimmingCharacters(in: .whitespacesAndNewlines) == requiredPhrase

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("REDEEM SEAL", title: "贖回「NG 待補拍」封條", trailing: "L3")

            EditorialUnderlineTabs(
                items: L3RedeemTab.allCases,
                selection: $l3RedeemTab,
                accentColor: CinemaTheme.safelightRed
            )

            switch l3RedeemTab {
            case .flashcards:
                if hasCards {
                    FlashcardChallengeView(
                        requiredCount: 3,
                        onUserEngaged: { silenceIfAutoMuteEnabled() }
                    ) {
                        coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "flashcards3")
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("尚未匯入任何閃卡牌組（可於「防線 → 代價與導流」匯入 Anki / CSV / Markdown）。")
                            .font(CinemaTheme.body(13))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        Button("改用導演承諾句贖回 →") {
                            l3RedeemTab = .phrase
                        }
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                    }
                }

            case .phrase:
                Text("一字不差寫下這句導演承諾，撕除今晚的 NG 封條：")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)

                Text(requiredPhrase)
                    .font(CinemaTheme.editorialSerif(18, weight: .bold))
                    .foregroundStyle(CinemaTheme.kodakGold)
                    .lineSpacing(4)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 6) {
                    TextField("在此輸入承諾句...", text: $typedRedemption)
                        .font(CinemaTheme.body(15))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .autocorrectionDisabled()
                        .padding(.vertical, 8)
                        .onChange(of: typedRedemption) { _, newValue in
                            if !newValue.isEmpty {
                                silenceIfAutoMuteEnabled()
                            }
                        }
                    EditorialRule(opacity: matches ? 0.65 : 0.25)
                }

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "redemptionPhrase")
                } label: {
                    Text("撕除 NG 封條並停止警報")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(
                    fill: matches ? CinemaTheme.kodakGold : CinemaTheme.celluloidSurface,
                    foreground: matches ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary
                ))
                .disabled(!matches)

            case .study:
                Text("跳轉至學習 App 專注停留滿 180 秒後返回，將自動撕除 NG 封條並核發雙倍充能：")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                studyRedirectRow(isRedemption: true)
            }
        }
    }

    private var l4LockedControls: some View {
        let ready = l4LifelineRemaining <= 0
        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("L4 LOCK", title: "最高鎖定：實體 QR 鑰匙 / 180 秒容錯")

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                silenceIfAutoMuteEnabled()
                showQRScanner = true
            } label: {
                Label("開啟相機掃描實體 QR Code 鑰匙", systemImage: "qrcode.viewfinder")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle())

            if coordinator.isAlarmSounding || coordinator.graceRemainingSeconds > 0.02 {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    coordinator.silenceAlarmForActiveTask()
                } label: {
                    Label("靜音等待 180 秒冷靜（畫面保持鎖定）", systemImage: "speaker.slash.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(
                    fill: CinemaTheme.celluloidSurface,
                    foreground: CinemaTheme.ivoryInk
                ))
            }

            Text("若目前出門在外無法掃碼，可等待下方 180 秒冷靜容錯倒數完成後向右滑動解除。")
                .font(CinemaTheme.body(12))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)

            HStack {
                Text("容錯冷靜倒數")
                    .font(CinemaTheme.body(13, weight: .medium))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                Spacer()
                Text(ready ? "已可滑動解鎖" : "\(l4LifelineRemaining)s")
                    .font(CinemaTheme.numeric(15, weight: .bold))
                    .foregroundStyle(ready ? CinemaTheme.kodakGold : CinemaTheme.safelightRed)
            }

            GeometryReader { geo in
                let maxTravel = max(1, geo.size.width - 54 - 8)
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(CinemaTheme.celluloidSurface)
                    Text(ready ? "向右滑動到底解除 L4 鎖定 >>>" : "等待冷靜倒數完成...")
                        .font(CinemaTheme.body(12, weight: .medium))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .frame(maxWidth: .infinity)
                    Circle()
                        .fill(ready ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary.opacity(0.35))
                        .frame(width: 50, height: 50)
                        .overlay {
                            Image(systemName: "chevron.right.2")
                                .foregroundStyle(CinemaTheme.cinemaObsidian)
                        }
                        .offset(x: 4 + l4SlideOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    guard ready else { return }
                                    l4SlideOffset = max(0, min(maxTravel, value.translation.width))
                                }
                                .onEnded { _ in
                                    guard ready else { return }
                                    if l4SlideOffset >= maxTravel * 0.85 {
                                        HapticAlarmEngine.shared.playSuccessPulse()
                                        coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "l4Lifeline")
                                    } else {
                                        withAnimation(.spring()) { l4SlideOffset = 0 }
                                    }
                                }
                        )
                }
            }
            .frame(height: 58)
        }
    }

    private func studyRedirectRow(isRedemption: Bool) -> some View {
        let enabledTargets = store.state.learningRedirectTargets.filter(\.isEnabled)
        let targets = enabledTargets.isEmpty
            ? Array(LearningRedirectTarget.defaultTargets.prefix(3))
            : Array(enabledTargets.prefix(3))

        return HStack(spacing: 8) {
            ForEach(targets) { target in
                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    LearningRedirectService.shared.beginRedirect(
                        to: target,
                        fromL3Breach: isRedemption,
                        store: store
                    ) { url in
                        openURL(url)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: target.symbolName)
                            .font(.caption2)
                        Text("改用 \(target.name)")
                            .font(CinemaTheme.body(12, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(CinemaTheme.patinaGreen.opacity(0.18))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(CinemaTheme.patinaGreen.opacity(0.55), lineWidth: 0.8)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
