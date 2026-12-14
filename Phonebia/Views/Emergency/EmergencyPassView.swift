import Combine
import SwiftUI

public struct EmergencyPassView: View {
    private enum FlowStage: Equatable {
        case configureRequest
        case coolingDown(total: Int, remaining: Int)
        case verificationGate
        case passIssued(UUID)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared

    public let isPresentedAsSheet: Bool

    @State private var selectedAppID: UUID?
    @State private var selectedReason: String = EmergencyConfig.presetReasons[0]
    @State private var customReason: String = ""
    @State private var selectedDurationMinutes: Int = 5
    @State private var stage: FlowStage = .configureRequest

    @State private var typedPhrase: String = ""
    @State private var holdProgress: Double = 0.0
    @State private var isHolding: Bool = false
    @State private var showSettingsSheet: Bool = false
    @State private var now: Date = Date()

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    @State private var lastWholeSecondTick: Date = Date()

    public init(isPresentedAsSheet: Bool = false) {
        self.isPresentedAsSheet = isPresentedAsSheet
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    silentChannelHeader

                    switch stage {
                    case .configureRequest:
                        requestConfigurationView
                    case .coolingDown(let total, let remaining):
                        cooldownStageView(total: total, remaining: remaining)
                    case .verificationGate:
                        verificationGateView
                    case .passIssued(let passID):
                        issuedPassView(passID: passID)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("無聲緊急通道")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if isPresentedAsSheet {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("關閉") {
                            router.emergencyFromActiveBreach = false
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showSettingsSheet = true
                    } label: {
                        Label("阻力設定", systemImage: "slider.horizontal.3")
                            .font(IndustrialTheme.mono(12, weight: .semibold))
                    }
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                if store.requiresPasscodeForSettings {
                    NavigationStack {
                        SettingsLockedOverlayView(sectionTitle: "EMERGENCY CONFIG")
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("關閉") { showSettingsSheet = false }
                                }
                            }
                    }
                } else {
                    EmergencySettingsSheet()
                }
            }
            .onAppear {
                syncInitialSelection()
            }
            .onChange(of: router.emergencyPreselectedAppID) { _, newValue in
                if let newValue {
                    selectedAppID = newValue
                    stage = .configureRequest
                }
            }
            .onReceive(timer) { tick in
                now = tick
                handleTimerTick(at: tick)
            }
        }
    }

    // MARK: - Derived Properties

    private var selectedApp: MonitoredApp? {
        if let selectedAppID, let found = store.findApp(id: selectedAppID) {
            return found
        }
        return store.state.monitoredApps.first
    }

    private var resolvedReason: String {
        if selectedReason == EmergencyConfig.presetReasons.last {
            let trimmed = customReason.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "其他緊急事務" : trimmed
        }
        return selectedReason
    }

    private var effectiveCooldown: Int {
        RuleEngine.effectiveCooldownSeconds(
            for: selectedApp,
            in: store.state,
            at: now,
            fromActiveBreach: isFromActiveBreach
        )
    }

    private var isFromActiveBreach: Bool {
        router.emergencyFromActiveBreach
    }

    private var hasValidReason: Bool {
        if selectedReason == EmergencyConfig.presetReasons.last && isFromActiveBreach {
            return customReason.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
        }
        return true
    }

    private var durationOptions: [Int] {
        RuleEngine.effectivePassDurationOptions(for: selectedApp, config: store.state.emergencyConfig)
    }

    // MARK: - Subviews

    private var silentChannelHeader: some View {
        HardwareCard(borderColor: IndustrialTheme.silentCyan.opacity(0.45)) {
            HStack(spacing: 12) {
                Image(systemName: "speaker.slash.fill")
                    .font(.title3)
                    .foregroundStyle(IndustrialTheme.silentCyan)
                    .frame(width: 40, height: 40)
                    .background(IndustrialTheme.silentCyan.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("SILENT CHANNEL · 全程無聲")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.silentCyan)
                    }
                    Text("申請與冷靜倒數期間絕不發出任何警報音，確保公眾場合真正急用時不尷尬。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                }
            }
        }
    }

    private var instantShortPassCard: some View {
        let minutes = max(1, min(3, store.state.emergencyConfig.instantPassDurationMinutes))
        return HardwareCard(borderColor: IndustrialTheme.safeEmerald.opacity(0.55)) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag(
                    "INSTANT",
                    title: "⚡ 極速短時通行（免等待秒開）",
                    trailing: "限時 \(minutes) 分鐘"
                )
                Text("真的在 5 秒內急需使用？點一下目標 App 立即無聲放行，時間一到自動恢復封鎖，完全不夠坐著耍廢。")
                    .font(.caption)
                    .foregroundStyle(IndustrialTheme.inkSecondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.state.monitoredApps) { app in
                            Button {
                                triggerInstantShortPass(for: app)
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: "bolt.fill")
                                        .font(.caption)
                                    Text(app.name)
                                        .font(IndustrialTheme.display(14, weight: .bold))
                                }
                                .padding(.horizontal, 13)
                                .padding(.vertical, 10)
                                .background(IndustrialTheme.safeEmerald)
                                .foregroundStyle(.black)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var requestConfigurationView: some View {
        VStack(spacing: 16) {
            if isFromActiveBreach {
                HardwareCard(borderColor: IndustrialTheme.cautionAmber.opacity(0.7)) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.shield.fill")
                            .font(.title3)
                            .foregroundStyle(IndustrialTheme.cautionAmber)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ACTIVE BREACH ESCALATION · 嚴格審核模式")
                                .font(IndustrialTheme.mono(11, weight: .bold))
                                .foregroundStyle(IndustrialTheme.cautionAmber)
                            Text("由攔截畫面轉入：已停用極速秒開，須強制冷靜至少 30 秒、填寫具體理由並記錄於誠實帳本。")
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }
                }
            } else if store.state.emergencyConfig.instantPassEnabled && !store.state.monitoredApps.isEmpty {
                instantShortPassCard
            }

            // Quota & Penalty readout
            let usedToday = RuleEngine.todayEmergencyCount(in: store.state, at: now)
            let quota = store.state.emergencyConfig.dailyFreeQuota
            let overQuota = RuleEngine.isOverDailyQuota(in: store.state, at: now)

            HardwareCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeaderTag(
                        "QUOTA",
                        title: "今日誠實額度與摩擦等級",
                        trailing: store.state.emergencyConfig.frictionMode.displayName
                    )
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("今日已申請")
                                .font(IndustrialTheme.mono(10))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                            Text(store.state.emergencyConfig.dailyQuotaEnabled ? "\(usedToday) / \(quota) 次" : "\(usedToday) 次（無上限）")
                                .font(IndustrialTheme.mono(18, weight: .bold))
                                .foregroundStyle(overQuota ? IndustrialTheme.cautionAmber : IndustrialTheme.inkPrimary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("本次冷靜等待")
                                .font(IndustrialTheme.mono(10))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                            Text("\(effectiveCooldown) 秒")
                                .font(IndustrialTheme.mono(18, weight: .bold))
                                .foregroundStyle(IndustrialTheme.silentCyan)
                        }
                    }
                    if overQuota && store.state.emergencyConfig.escalateCooldownWhenOverQuota {
                        Text("已達今日免費額度上限，冷靜時間已自動加倍並將標記於每週誠實帳本。")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.cautionAmber)
                    }
                }
            }

            // Select App
            HardwareCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeaderTag("TARGET", title: "1. 選擇急需開啟的 APP")

                    if store.state.monitoredApps.isEmpty {
                        Text("目前沒有受控 App。")
                            .font(.subheadline)
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(store.state.monitoredApps) { app in
                                    let selected = selectedApp?.id == app.id
                                    Button {
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        selectedAppID = app.id
                                        if let firstValid = durationOptions.first, !durationOptions.contains(selectedDurationMinutes) {
                                            selectedDurationMinutes = firstValid
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: app.symbolName)
                                            Text(app.name)
                                                .font(IndustrialTheme.display(14, weight: .bold))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(selected ? IndustrialTheme.silentCyan.opacity(0.2) : IndustrialTheme.elevatedSurface)
                                        .foregroundStyle(selected ? IndustrialTheme.silentCyan : IndustrialTheme.inkPrimary)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .strokeBorder(selected ? IndustrialTheme.silentCyan : Color.clear, lineWidth: 1.5)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    SectionHeaderTag("DURATION", title: "2. 選擇通行時效（逾期自動恢復封鎖）")
                        .padding(.top, 4)

                    HStack(spacing: 10) {
                        ForEach(durationOptions, id: \.self) { mins in
                            let selected = selectedDurationMinutes == mins
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedDurationMinutes = mins
                            } label: {
                                Text("\(mins) 分鐘")
                                    .font(IndustrialTheme.mono(13, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selected ? IndustrialTheme.silentCyan : IndustrialTheme.elevatedSurface)
                                    .foregroundStyle(selected ? .black : IndustrialTheme.inkPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    SectionHeaderTag("REASON", title: "3. 聲明具體理由（將寫入誠實帳本）")
                        .padding(.top, 4)

                    VStack(spacing: 8) {
                        ForEach(EmergencyConfig.presetReasons, id: \.self) { reason in
                            let selected = selectedReason == reason
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedReason = reason
                            } label: {
                                HStack {
                                    Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(selected ? IndustrialTheme.silentCyan : IndustrialTheme.inkSecondary)
                                    Text(reason)
                                        .font(.subheadline)
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                    Spacer()
                                }
                                .padding(10)
                                .background(IndustrialTheme.elevatedSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }

                        if selectedReason == EmergencyConfig.presetReasons.last {
                            TextField("請輸入實際急事內容...", text: $customReason)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                }
            }

            Button {
                startCooldown()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                    Text("開始無聲冷靜倒數（\(effectiveCooldown) 秒）")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.silentCyan, foreground: .black))
            .disabled(selectedApp == nil || !hasValidReason)
        }
    }

    private func cooldownStageView(total: Int, remaining: Int) -> some View {
        let progress = total > 0 ? Double(total - remaining) / Double(total) : 1.0
        return HardwareCard(borderColor: IndustrialTheme.silentCyan.opacity(0.5)) {
            VStack(spacing: 20) {
                SectionHeaderTag("COOLDOWN", title: "無聲冷靜期進行中", trailing: "ZERO AUDIO")

                VernierDialView(
                    progress: progress,
                    centerValue: "\(remaining)s",
                    centerCaption: "HOLD YOUR IMPULSE",
                    accentColor: IndustrialTheme.silentCyan,
                    size: 196
                )

                VStack(spacing: 6) {
                    Text("正在確認你真的需要使用「\(selectedApp?.name ?? "")」")
                        .font(IndustrialTheme.display(16, weight: .bold))
                        .multilineTextAlignment(.center)
                    Text("聲明理由：\(resolvedReason)")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                }

                Button("取消申請，其實不需要看") {
                    router.emergencyFromActiveBreach = false
                    stage = .configureRequest
                }
                .font(IndustrialTheme.mono(12, weight: .semibold))
                .foregroundStyle(IndustrialTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }

    private var verificationGateView: some View {
        let cfg = store.state.emergencyConfig
        let phraseMatches = !cfg.frictionMode.requiresPhrase
            || typedPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
                == cfg.commitmentPhrase.trimmingCharacters(in: .whitespacesAndNewlines)

        return HardwareCard(borderColor: IndustrialTheme.silentCyan.opacity(0.6)) {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeaderTag("VERIFY", title: "意圖確認門檻", trailing: cfg.frictionMode.displayName)

                if cfg.frictionMode.requiresPhrase {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("請一字不差輸入以下承諾句：")
                            .font(.subheadline)
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                        Text(cfg.commitmentPhrase)
                            .font(IndustrialTheme.mono(14, weight: .bold))
                            .foregroundStyle(IndustrialTheme.silentCyan)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(IndustrialTheme.elevatedSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        TextField("在此輸入承諾句...", text: $typedPhrase)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                    }
                }

                if cfg.frictionMode.requiresHold {
                    VStack(spacing: 12) {
                        Text("長按下方按鈕 \(cfg.holdDurationSeconds) 秒不放以核發通行證")
                            .font(.subheadline)
                            .foregroundStyle(IndustrialTheme.inkSecondary)

                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(IndustrialTheme.elevatedSurface)
                                .frame(height: 58)

                            GeometryReader { geo in
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(IndustrialTheme.silentCyan.opacity(0.35))
                                    .frame(width: geo.size.width * holdProgress, height: 58)
                            }
                            .frame(height: 58)

                            HStack(spacing: 8) {
                                Image(systemName: isHolding ? "hand.tap.fill" : "hand.tap")
                                Text(phraseMatches ? (isHolding ? "保持按住..." : "長按核發 \(selectedDurationMinutes) 分鐘通行證") : "請先完成上方承諾句輸入")
                                    .font(IndustrialTheme.mono(13, weight: .bold))
                            }
                            .foregroundStyle(phraseMatches ? IndustrialTheme.inkPrimary : IndustrialTheme.inkSecondary)
                        }
                        .contentShape(Rectangle())
                        .onLongPressGesture(
                            minimumDuration: Double(cfg.holdDurationSeconds),
                            maximumDistance: 40,
                            pressing: { pressing in
                                guard phraseMatches else {
                                    isHolding = false
                                    holdProgress = 0
                                    return
                                }
                                isHolding = pressing
                                if !pressing {
                                    holdProgress = 0
                                }
                            },
                            perform: {
                                guard phraseMatches else { return }
                                issuePassNow()
                            }
                        )
                    }
                } else {
                    Button {
                        issuePassNow()
                    } label: {
                        Text("核發 \(selectedDurationMinutes) 分鐘無聲通行證")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.silentCyan, foreground: .black))
                    .disabled(!phraseMatches)
                }

                Button("取消並退回") {
                    router.emergencyFromActiveBreach = false
                    stage = .configureRequest
                }
                .font(IndustrialTheme.mono(12, weight: .semibold))
                .foregroundStyle(IndustrialTheme.inkSecondary)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func issuedPassView(passID: UUID) -> some View {
        let activePass = store.state.activePasses.first { $0.id == passID && $0.isActive(at: now) }
        return HardwareCard(borderColor: IndustrialTheme.safeEmerald.opacity(0.6)) {
            VStack(spacing: 16) {
                SectionHeaderTag("ISSUED", title: "無聲通行證已核發")

                if let pass = activePass {
                    VernierDialView(
                        progress: Double(pass.remainingSeconds(at: now)) / Double(max(1, selectedDurationMinutes * 60)),
                        centerValue: formatMMSS(pass.remainingSeconds(at: now)),
                        centerCaption: "PASS ACTIVE",
                        accentColor: IndustrialTheme.safeEmerald,
                        size: 170
                    )

                    Text(store.state.emergencyConfig.strictPassExpiryAlarm
                         ? "嚴格到期守衛已啟動：時間一到將於背景強制拉響警報，直到你切回 Phonebia 關閉。"
                         : "\(pass.appName) 目前不會跳出警報。時間結束後將立即恢復封鎖。")
                        .font(.subheadline)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                        .multilineTextAlignment(.center)

                    if let app = store.findApp(id: pass.appID), let url = app.launchURL {
                        Button {
                            openURL(url)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.up.right.square.fill")
                                Text("立即開啟 \(pass.appName)")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.safeEmerald, foreground: .black))
                    }

                    Button("我已處理完畢，提前結束通行證") {
                        store.revokeEmergencyPass(id: pass.id)
                        PassEnforcementService.shared.disarm(forAppID: pass.appID)
                        NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
                        stage = .configureRequest
                    }
                    .font(IndustrialTheme.mono(12, weight: .bold))
                    .foregroundStyle(IndustrialTheme.signalOrange)
                } else {
                    Text("此通行證已到期，防線已自動重新啟動。")
                        .font(.subheadline)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                    Button("返回") {
                        stage = .configureRequest
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.elevatedSurface, foreground: IndustrialTheme.inkPrimary))
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Helpers

    private func syncInitialSelection() {
        if let pre = router.emergencyPreselectedAppID, store.findApp(id: pre) != nil {
            selectedAppID = pre
        } else if selectedAppID == nil {
            selectedAppID = store.state.monitoredApps.first?.id
        }
        if let firstDur = durationOptions.first, !durationOptions.contains(selectedDurationMinutes) {
            selectedDurationMinutes = firstDur
        }
    }

    private func startCooldown() {
        HapticAlarmEngine.shared.playHardwareClick()
        typedPhrase = ""
        holdProgress = 0
        isHolding = false
        let cooldown = effectiveCooldown
        lastWholeSecondTick = Date()
        stage = .coolingDown(total: cooldown, remaining: cooldown)
    }

    private func handleTimerTick(at tick: Date) {
        switch stage {
        case .coolingDown(let total, let remaining):
            if tick.timeIntervalSince(lastWholeSecondTick) >= 1.0 {
                lastWholeSecondTick = tick
                let next = remaining - 1
                if next <= 0 {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    if store.state.emergencyConfig.frictionMode == .cooldownOnly {
                        issuePassNow()
                    } else {
                        stage = .verificationGate
                    }
                } else {
                    stage = .coolingDown(total: total, remaining: next)
                }
            }
        case .verificationGate:
            if isHolding {
                let holdTotal = max(1.0, Double(store.state.emergencyConfig.holdDurationSeconds))
                holdProgress = min(1.0, holdProgress + 0.1 / holdTotal)
            }
        default:
            break
        }
    }

    private func triggerInstantShortPass(for app: MonitoredApp) {
        HapticAlarmEngine.shared.playSuccessPulse()
        let minutes = max(1, min(3, store.state.emergencyConfig.instantPassDurationMinutes))
        selectedAppID = app.id
        selectedDurationMinutes = minutes
        let pass = store.issueInstantShortPass(for: app)
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass)
        if store.state.emergencyConfig.strictPassExpiryAlarm {
            PassEnforcementService.shared.armEnforcement(for: pass)
        }
        stage = .passIssued(pass.id)
        if let url = app.launchURL {
            openURL(url)
        }
    }

    private func issuePassNow() {
        guard let app = selectedApp else { return }
        HapticAlarmEngine.shared.playSuccessPulse()
        let wasFromActiveBreach = isFromActiveBreach
        let pass = store.issueEmergencyPass(
            for: app,
            reason: resolvedReason,
            durationMinutes: selectedDurationMinutes,
            cooldownWaitedSeconds: effectiveCooldown,
            fromActiveBreach: wasFromActiveBreach
        )
        router.emergencyFromActiveBreach = false
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass)
        if store.state.emergencyConfig.strictPassExpiryAlarm {
            PassEnforcementService.shared.armEnforcement(for: pass)
        }
        isHolding = false
        holdProgress = 0
        stage = .passIssued(pass.id)
    }

    private func formatMMSS(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
