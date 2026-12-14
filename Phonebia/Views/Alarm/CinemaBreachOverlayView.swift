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

            VStack(spacing: 12) {
                topTelemetryBar

                if level >= 2 {
                    gossipMarqueeBanner
                }

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 14) {
                        levelHeroCard(settings: settings)

                        if level >= 2 && coordinator.graceRemainingSeconds > 0.02 {
                            detonationCountdownBar
                        } else if level <= 1 && coordinator.graceRemainingSeconds > 0.02 {
                            graceBufferBanner
                        }

                        if level >= 2 {
                            detonationStatusStrip
                        }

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
                            .font(CinemaTheme.mono(11, weight: .semibold))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .multilineTextAlignment(.center)
                            .underline()
                    }
                    .padding(.bottom, 6)
                }
            }
            .padding(.horizontal, 18)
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
                coordinator.redeemActiveBreach(outcome: .dismissed)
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

    // MARK: - Background & Top Bars

    @ViewBuilder
    private func backgroundLayer(settings: AlarmSettings) -> some View {
        ZStack {
            CinemaTheme.cinemaObsidian.ignoresSafeArea()

            if settings.theme == .customMedia, let media = resolveCustomMedia() {
                AnimatedMediaView(item: media, contentMode: .scaleAspectFill)
                    .ignoresSafeArea()
                    .opacity(0.45)
            }

            if level >= 2 && session.detonationMode.isSilentHapticOnly {
                TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
                    // Strictly <= 2 Hz safe visual pulse
                    let wave = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 4.0)
                    RoundedRectangle(cornerRadius: 0)
                        .strokeBorder(CinemaTheme.safelightRed.opacity(0.25 + 0.55 * wave), lineWidth: 5)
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
        return HStack {
            HStack(spacing: 8) {
                StatusLED(
                    color: level >= 2 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold,
                    pulsing: true,
                    size: 8
                )
                Text("L\(level) · TAKE \(session.takeNumber)")
                    .font(CinemaTheme.mono(12, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
            }

            Spacer()

            Text(String(format: "CUT+%02d:%02d", elapsed / 60, elapsed % 60))
                .font(CinemaTheme.mono(12, weight: .bold))
                .foregroundStyle(level >= 2 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                .monospacedDigit()

            if session.isTestPreview {
                Button("結束預覽") {
                    coordinator.dismissActiveBreach(outcome: .abortedInGraceWindow)
                }
                .font(CinemaTheme.mono(11, weight: .bold))
                .foregroundStyle(CinemaTheme.cinemaObsidian)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(CinemaTheme.kodakGold)
                .clipShape(Capsule())
            }
        }
        .padding(.top, 8)
    }

    private var gossipMarqueeBanner: some View {
        let headline = EscalationEngine.gossipHeadline(
            appName: session.app.name,
            focusTitle: session.activeFocusTitle,
            weeklyAppBreaches: session.weeklyAppBreachCount
        )
        return VStack(spacing: 4) {
            HazardStripesView(primary: CinemaTheme.hazardAmber, secondary: CinemaTheme.safelightRed)
                .frame(height: 6)
            Text(headline)
                .font(CinemaTheme.mono(11, weight: .bold))
                .foregroundStyle(CinemaTheme.hazardAmber)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            HazardStripesView(primary: CinemaTheme.hazardAmber, secondary: CinemaTheme.safelightRed)
                .frame(height: 6)
        }
        .background(CinemaTheme.safelightRed.opacity(0.24))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(CinemaTheme.hazardAmber.opacity(0.6), lineWidth: 1)
        )
    }

    // MARK: - Hero Viewfinder Card (with Metal Film Burn on L3+)

    @ViewBuilder
    private func levelHeroCard(settings: AlarmSettings) -> some View {
        let elapsedFloat = Float(max(0.0, now.timeIntervalSince(session.startedAt)))
        let soberPct = Int(round(RuleEngine.todaySoberRatio(in: store.state, at: now) * 100))

        let coreCard = CelluloidCard(
            padding: 18,
            borderColor: level >= 2 ? CinemaTheme.safelightRed.opacity(0.65) : CinemaTheme.kodakGold.opacity(0.45)
        ) {
            VStack(spacing: 12) {
                HStack {
                    Text(session.app.name.uppercased())
                        .font(CinemaTheme.mono(11, weight: .bold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(CinemaTheme.kodakGold)
                        .clipShape(Capsule())

                    Text(session.ruleTitle)
                        .font(CinemaTheme.mono(11, weight: .semibold))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .lineLimit(1)

                    Spacer()

                    if level >= 3 {
                        Text("NG 待補拍")
                            .font(CinemaTheme.mono(10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(CinemaTheme.safelightRed)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }

                if level <= 1 {
                    Text("TAKE \(session.takeNumber) — 這顆鏡頭又 NG 了？")
                        .font(CinemaTheme.serif(22, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .multilineTextAlignment(.center)
                } else if level == 2 {
                    Text(session.warningHeadline)
                        .font(CinemaTheme.serif(21, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .multilineTextAlignment(.center)
                } else {
                    Text(level == 4 ? "L4 最高規格：膠捲鎖死等待實體鑰匙" : "底片燒熔！今晚海報已被蓋上 NG 封條")
                        .font(CinemaTheme.serif(20, weight: .bold))
                        .foregroundStyle(CinemaTheme.hazardAmber)
                        .multilineTextAlignment(.center)
                }

                Text("今日清醒時間保留：\(soberPct)% · 目標：\(session.app.name)")
                    .font(CinemaTheme.mono(11, weight: .semibold))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            }
        }

        if level >= 3 {
            GeometryReader { geo in
                coreCard
                    .layerEffect(
                        ShaderLibrary.filmBurn(
                            .float2(Float(geo.size.width), Float(geo.size.height)),
                            .float(elapsedFloat),
                            .float(0.88)
                        ),
                        maxSampleOffset: CGSize(width: 12, height: 12)
                    )
            }
            .frame(minHeight: 168)
        } else {
            coreCard
        }
    }

    private var graceBufferBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "hand.raised.fill")
            Text(String(format: "手滑緩衝 %.1fs — 立即退回主畫面免記帳", coordinator.graceRemainingSeconds))
                .font(CinemaTheme.mono(11, weight: .bold))
        }
        .foregroundStyle(CinemaTheme.kodakGold)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(Capsule())
    }

    private var detonationCountdownBar: some View {
        let remaining = coordinator.graceRemainingSeconds
        let countDigit = max(1, Int(ceil(remaining * 1.5)))
        let progress = max(0.0, min(1.0, 1.0 - remaining / 2.0))

        return CelluloidCard(borderColor: CinemaTheme.safelightRed.opacity(0.75)) {
            VStack(spacing: 10) {
                HStack {
                    Text("社死引爆倒數（退回桌面可中止）")
                        .font(CinemaTheme.mono(11, weight: .bold))
                        .foregroundStyle(CinemaTheme.hazardAmber)
                    Spacer()
                    Text("\(countDigit) → 0")
                        .font(CinemaTheme.mono(18, weight: .bold))
                        .foregroundStyle(CinemaTheme.safelightRed)
                        .monospacedDigit()
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(CinemaTheme.elevatedReel)
                            .frame(height: 10)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(CinemaTheme.safelightRed)
                            .frame(width: max(8, geo.size.width * progress), height: 10)
                    }
                }
                .frame(height: 10)
            }
        }
    }

    private var detonationStatusStrip: some View {
        HStack(spacing: 10) {
            if let reason = session.detonationMode.statusReason {
                Image(systemName: "iphone.radiowaves.left.and.right")
                    .foregroundStyle(CinemaTheme.hazardAmber)
                Text(reason)
                    .font(CinemaTheme.mono(11, weight: .semibold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                Spacer()
            } else {
                OscilloscopeView(
                    level: audio.currentMeterLevel,
                    barCount: 24,
                    color: CinemaTheme.safelightRed,
                    active: coordinator.isAlarmSounding
                )
            }
        }
        .padding(10)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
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
        CelluloidCard {
            VStack(spacing: 12) {
                if showBreathing {
                    BreathingExerciseView(durationSeconds: 10) {
                        coordinator.dismissActiveBreach(outcome: .dismissed)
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
                        fill: CinemaTheme.elevatedReel,
                        foreground: CinemaTheme.ivoryInk
                    ))
                }

                studyRedirectRow(isRedemption: false)

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    coordinator.dismissActiveBreach(outcome: .dismissed)
                } label: {
                    Text("放下手機，結束這顆 NG 鏡頭")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())
            }
        }
    }

    private var l2Controls: some View {
        CelluloidCard {
            VStack(spacing: 14) {
                Picker("解鎖方式", selection: $l2UnlockTab) {
                    ForEach(L2UnlockTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)

                switch l2UnlockTab {
                case .grounding:
                    GroundingExerciseView(durationSeconds: 30) {
                        coordinator.dismissActiveBreach(outcome: .dismissed)
                    }
                case .declare:
                    VStack(alignment: .leading, spacing: 10) {
                        Text("大聲在心裡宣告你現在真正要回去做的事（至少 4 字）：")
                            .font(.caption)
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        TextField("例如：回去把藥理學講義讀完", text: $declaredIntent)
                            .textFieldStyle(.roundedBorder)
                        let valid = declaredIntent.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4
                        Button {
                            HapticAlarmEngine.shared.playSuccessPulse()
                            coordinator.dismissActiveBreach(outcome: .dismissed)
                        } label: {
                            Text("確認宣告，回到原本片場")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle(
                            fill: valid ? CinemaTheme.kodakGold : CinemaTheme.elevatedReel,
                            foreground: valid ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary
                        ))
                        .disabled(!valid)
                    }
                case .study:
                    studyRedirectRow(isRedemption: false)
                }
            }
        }
    }

    private var l3RedemptionControls: some View {
        let hasCards = store.state.flashcardDecks.contains { !$0.cards.isEmpty }
        let matches = typedRedemption.trimmingCharacters(in: .whitespacesAndNewlines) == requiredPhrase

        return CelluloidCard(borderColor: CinemaTheme.safelightRed.opacity(0.6)) {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader("REDEEM", title: "贖回「NG 待補拍」封條", trailing: "L3")

                Picker("贖回方式", selection: $l3RedeemTab) {
                    ForEach(L3RedeemTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)

                switch l3RedeemTab {
                case .flashcards:
                    if hasCards {
                        FlashcardChallengeView(requiredCount: 3) {
                            coordinator.redeemActiveBreach(outcome: .dismissed)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("尚未匯入任何閃卡牌組（可於「防線與工具 → 代價與導流」匯入 Anki / CSV / Markdown）。")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            Button("改用承諾句贖回") {
                                l3RedeemTab = .phrase
                            }
                            .font(CinemaTheme.mono(11, weight: .bold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                        }
                    }

                case .phrase:
                    Text("一字不差輸入導演承諾句以撕除今晚 NG 封條：")
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)

                    Text(requiredPhrase)
                        .font(CinemaTheme.serif(15, weight: .bold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(CinemaTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    TextField("輸入承諾句...", text: $typedRedemption)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        coordinator.redeemActiveBreach(outcome: .dismissed)
                    } label: {
                        Text("撕除 NG 封條並停止警報")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle(
                        fill: matches ? CinemaTheme.kodakGold : CinemaTheme.elevatedReel,
                        foreground: matches ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary
                    ))
                    .disabled(!matches)

                case .study:
                    Text("跳轉至學習 App 專注停留滿 180 秒後返回，將自動撕除 NG 封條並核發雙倍充能：")
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    studyRedirectRow(isRedemption: true)
                }
            }
        }
    }

    private var l4LockedControls: some View {
        let ready = l4LifelineRemaining <= 0
        return CelluloidCard(borderColor: CinemaTheme.safelightRed.opacity(0.8)) {
            VStack(alignment: .leading, spacing: 14) {
                ReelSectionHeader("L4 LOCK", title: "最高鎖定：實體 QR 鑰匙 / 180 秒容錯")

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    showQRScanner = true
                } label: {
                    Label("開啟相機掃描實體 QR Code 鑰匙", systemImage: "qrcode.viewfinder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())

                Text("若你目前出門在外無法掃碼，可等待下方 180 秒冷靜容錯救生索倒數完成後向右滑動解除。")
                    .font(.caption)
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)

                HStack {
                    Text("容錯冷靜倒數")
                        .font(CinemaTheme.mono(11, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                    Spacer()
                    Text(ready ? "已可滑動解鎖" : "\(l4LifelineRemaining)s")
                        .font(CinemaTheme.mono(14, weight: .bold))
                        .foregroundStyle(ready ? CinemaTheme.kodakGold : CinemaTheme.safelightRed)
                        .monospacedDigit()
                }

                GeometryReader { geo in
                    let maxTravel = max(1, geo.size.width - 54 - 8)
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 28)
                            .fill(CinemaTheme.elevatedReel)
                        Text(ready ? "向右滑動到底解除 L4 鎖定 >>>" : "等待冷靜倒數完成...")
                            .font(CinemaTheme.mono(11, weight: .bold))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .frame(maxWidth: .infinity)
                        Circle()
                            .fill(ready ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary.opacity(0.4))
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
                                            coordinator.redeemActiveBreach(outcome: .dismissed)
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
                    HStack(spacing: 4) {
                        Image(systemName: target.symbolName)
                            .font(.caption2)
                        Text("改用 \(target.name)")
                            .font(CinemaTheme.mono(11, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(CinemaTheme.tealAccent.opacity(0.28))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9)
                            .strokeBorder(CinemaTheme.tealAccent, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
