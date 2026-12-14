import SwiftUI

public enum RulesEmbeddedMode: Sendable {
    case all
    case appsAndWebsites
    case schedules
}

public struct RulesView: View {
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var showAddApp = false
    @State private var showAddWebsite = false
    @State private var editingSchedule: ScheduleRule?
    @State private var showNewSchedule = false
    @State private var lockErrorAlert = false
    @State private var showPasscodeSetup = false

    public let embeddedMode: RulesEmbeddedMode?

    public init(embeddedMode: RulesEmbeddedMode? = nil) {
        self.embeddedMode = embeddedMode
    }

    public var body: some View {
        if let mode = embeddedMode {
            embeddedContent(mode: mode)
                .sheet(isPresented: $showAddApp) {
                    AddAppSheet()
                }
                .sheet(isPresented: $showAddWebsite) {
                    AddWebsiteSheet()
                }
                .sheet(isPresented: $showNewSchedule) {
                    ScheduleEditorSheet(existing: nil)
                }
                .sheet(item: $editingSchedule) { rule in
                    ScheduleEditorSheet(existing: rule)
                }
                .sheet(isPresented: $showPasscodeSetup) {
                    PasscodeSetupSheet()
                }
                .alert("規則已進入反作弊鎖定", isPresented: $lockErrorAlert) {
                    Button("明白", role: .cancel) {}
                } message: {
                    Text("此排程目前處於 Lock-in 鎖定保護期間，結束前無法停用或刪除。")
                }
        } else {
            NavigationStack {
                Group {
                    if store.requiresPasscodeForSettings {
                        SettingsLockedOverlayView(sectionTitle: "RULES")
                    } else {
                        ScrollView {
                            embeddedContent(mode: .all)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                        }
                    }
                }
                .background(IndustrialTheme.background.ignoresSafeArea())
                .navigationTitle("封鎖規則與名單")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            showPasscodeSetup = true
                        } label: {
                            Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                                .font(.subheadline.bold())
                                .foregroundStyle(store.state.settingsLockEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                        }
                    }
                    if !store.requiresPasscodeForSettings {
                        ToolbarItem(placement: .topBarTrailing) {
                            Menu {
                                Button {
                                    showAddApp = true
                                } label: {
                                    Label("選擇受控 App", systemImage: "plus.app")
                                }
                                Button {
                                    showAddWebsite = true
                                } label: {
                                    Label("新增封鎖網站", systemImage: "globe.badge.chevron.backward")
                                }
                                Button {
                                    showNewSchedule = true
                                } label: {
                                    Label("新增禁用時段", systemImage: "clock.badge.plus")
                                }
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)
                            }
                        }
                    }
                }
                .sheet(isPresented: $showAddApp) {
                    AddAppSheet()
                }
                .sheet(isPresented: $showAddWebsite) {
                    AddWebsiteSheet()
                }
                .sheet(isPresented: $showNewSchedule) {
                    ScheduleEditorSheet(existing: nil)
                }
                .sheet(item: $editingSchedule) { rule in
                    ScheduleEditorSheet(existing: rule)
                }
                .sheet(isPresented: $showPasscodeSetup) {
                    PasscodeSetupSheet()
                }
                .alert("規則已進入反作弊鎖定", isPresented: $lockErrorAlert) {
                    Button("明白", role: .cancel) {}
                } message: {
                    Text("此排程目前處於 Lock-in 鎖定保護期間，結束前無法停用或刪除。")
                }
            }
        }
    }

    @ViewBuilder
    private func embeddedContent(mode: RulesEmbeddedMode) -> some View {
        VStack(spacing: 16) {
            if mode == .all || mode == .appsAndWebsites {
                if let banner = store.statusBannerMessage {
                    syncToastBanner(banner)
                }
                automationConnectionCard
                callBypassCard
                monitoredAppsSection
                blockedWebsitesSection
            }
            if mode == .all || mode == .schedules {
                if mode == .schedules {
                    quickLockControlCard
                }
                schedulesSection
            }
        }
    }

    private var quickLockControlCard: some View {
        let activeQL = store.state.quickLock?.endsAt ?? .distantPast > Date()
        return CelluloidCard(borderColor: activeQL ? CinemaTheme.kodakGold.opacity(0.6) : CinemaTheme.hairline) {
            VStack(alignment: .leading, spacing: 10) {
                ReelSectionHeader("LOCK", title: "即時專注鎖定（Quick Lock）")
                Text(activeQL ? "目前正處於即時專注鎖定中，所有受控 App 均已強制警戒。" : "需要立即封鎖所有受控 App 一段時間？可直接啟動即時鎖定。")
                    .font(.caption)
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    if activeQL {
                        store.clearQuickLock()
                    } else {
                        router.presentQuickLockSheet = true
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: activeQL ? "lock.open.fill" : "lock.fill")
                        Text(activeQL ? "解除目前即時鎖定" : "設定即時專注鎖定")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(
                    fill: activeQL ? CinemaTheme.elevatedReel : CinemaTheme.kodakGold,
                    foreground: activeQL ? CinemaTheme.ivoryInk : CinemaTheme.cinemaObsidian
                ))
            }
        }
    }

    private func syncToastBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(IndustrialTheme.safeEmerald)
            Text(message)
                .font(IndustrialTheme.mono(12, weight: .bold))
                .foregroundStyle(IndustrialTheme.inkPrimary)
            Spacer()
            Button {
                store.statusBannerMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.bold())
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
        .padding(12)
        .background(IndustrialTheme.safeEmerald.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var automationConnectionCard: some View {
        let isReady = store.hasAnyShortcutSetup
        return HardwareCard(
            borderColor: isReady
                ? IndustrialTheme.safeEmerald.opacity(0.5)
                : IndustrialTheme.cautionAmber.opacity(0.65)
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    StatusLED(
                        color: isReady ? IndustrialTheme.safeEmerald : IndustrialTheme.cautionAmber,
                        pulsing: !isReady,
                        size: 8
                    )
                    Text(isReady ? "通用自動攔截已連動" : "尚未連動 iOS 捷徑自動化（開關還不會真攔截）")
                        .font(IndustrialTheme.display(15, weight: .bold))
                        .foregroundStyle(isReady ? IndustrialTheme.safeEmerald : IndustrialTheme.cautionAmber)
                }

                if isReady {
                    Text("全機只需 1 條通用捷徑即可運作。現在只要在下方直接開關任何 App，設定就會即時生效。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    Text("免費側載 App 必須靠 iOS「捷徑自動化」監聽開啟 App。我們已簡化為全機只需建 1 條通用捷徑，設定後在下方開關 App 就自動生效！")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                }

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    router.presentOnboardingWizard = true
                } label: {
                    HStack {
                        Image(systemName: isReady ? "checkmark.shield.fill" : "bolt.shield.fill")
                        Text(isReady ? "查看通用捷徑設定與最近觸發紀錄" : "60 秒完成唯一 1 條通用捷徑設定 →")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(IndustrialTheme.mono(12, weight: .bold))
                    .foregroundStyle(isReady ? IndustrialTheme.inkPrimary : .black)
                    .padding(10)
                    .background(isReady ? IndustrialTheme.elevatedSurface : IndustrialTheme.cautionAmber)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
        }
    }

    private var callBypassCard: some View {
        HardwareCard(
            borderColor: store.state.allowAccessDuringCalls
                ? IndustrialTheme.safeEmerald.opacity(0.45)
                : IndustrialTheme.hairline
        ) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag(
                    "CALLS",
                    title: "通話中自動放行",
                    trailing: store.state.allowAccessDuringCalls ? "ENABLED" : "OFF"
                )

                Toggle("來電／通話時不攔截任何 App", isOn: Binding(
                    get: { store.state.allowAccessDuringCalls },
                    set: { newValue in
                        HapticAlarmEngine.shared.playHardwareClick()
                        store.setAllowAccessDuringCalls(newValue)
                    }
                ))
                .font(IndustrialTheme.display(15, weight: .semibold))
                .foregroundStyle(IndustrialTheme.inkPrimary)
                .tint(IndustrialTheme.safeEmerald)

                Text("透過系統 CallKit 與語音通話音訊路由偵測，適用於所有支援通話的 App（電話、FaceTime、LINE、Messenger、WhatsApp、Discord 等）。建議同時保持 LINE「設定 → 通話 → 整合 iPhone 通話功能」開啟，接聽來電時即不會觸發封鎖。")
                    .font(.caption)
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
    }

    private var monitoredAppsSection: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeaderTag("APPS", title: "受控 APP 清單")
                    Button {
                        showAddApp = true
                    } label: {
                        Text("+ 選擇 App")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                }

                if store.state.monitoredApps.isEmpty {
                    Text("尚未加入任何受控 App，點擊右上「+ 選擇 App」即可從本機已安裝名單多選。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    ForEach(store.state.monitoredApps) { app in
                        let status = appEnforcementStatus(for: app)
                        HStack(spacing: 10) {
                            Image(systemName: app.symbolName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(IndustrialTheme.color(fromHex: app.accentHex))
                                .frame(width: 34, height: 34)
                                .background(IndustrialTheme.background)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(app.name)
                                    .font(IndustrialTheme.display(15, weight: .bold))
                                    .foregroundStyle(IndustrialTheme.inkPrimary)
                                Text(status.label)
                                    .font(IndustrialTheme.mono(10, weight: .semibold))
                                    .foregroundStyle(status.color)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Picker("嚴格度", selection: Binding(
                                get: { app.strictness },
                                set: { newStrictness in
                                    var copy = app
                                    copy.strictness = newStrictness
                                    store.updateMonitoredApp(copy)
                                }
                            )) {
                                Text("標準").tag(StrictnessLevel.standard)
                                Text("極嚴格").tag(StrictnessLevel.strict)
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()

                            Toggle("", isOn: Binding(
                                get: { app.isEnabled },
                                set: { _ in
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    store.toggleAppEnabled(id: app.id)
                                }
                            ))
                            .labelsHidden()
                            .tint(IndustrialTheme.signalOrange)

                            Button(role: .destructive) {
                                store.deleteMonitoredApp(id: app.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                        }
                        .padding(10)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
    }

    private var blockedWebsitesSection: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeaderTag("WEB", title: "特定網站封鎖（Safari 延伸功能）")
                    Button {
                        showAddWebsite = true
                    } label: {
                        Text("+ 新增網站")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                }

                if store.state.blockedWebsites.isEmpty {
                    Text("可封鎖特定網域（例如 facebook.com、youtube.com、dcard.tw）。在 Safari 開啟被鎖網站時將立即擋下頁面並觸發警報。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    ForEach(store.state.blockedWebsites) { site in
                        HStack(spacing: 10) {
                            Image(systemName: "globe")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(site.isEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                                .frame(width: 32, height: 32)
                                .background(IndustrialTheme.background)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(site.displayName)
                                    .font(IndustrialTheme.display(14, weight: .bold))
                                    .foregroundStyle(IndustrialTheme.inkPrimary)
                                Text("\(site.domain) · \(site.isEnabled ? (site.alwaysBlock ? "24H 永遠鎖" : "跟隨禁用排程") : "已暫停")")
                                    .font(IndustrialTheme.mono(10, weight: .medium))
                                    .foregroundStyle(site.isEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                store.toggleWebsiteAlwaysBlock(id: site.id)
                            } label: {
                                Text(site.alwaysBlock ? "24H" : "排程")
                                    .font(IndustrialTheme.mono(10, weight: .bold))
                                    .foregroundStyle(site.alwaysBlock ? .white : IndustrialTheme.inkPrimary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(site.alwaysBlock ? IndustrialTheme.alertCrimson : IndustrialTheme.background)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                            .buttonStyle(.plain)

                            Toggle("", isOn: Binding(
                                get: { site.isEnabled },
                                set: { _ in
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    store.toggleWebsiteEnabled(id: site.id)
                                }
                            ))
                            .labelsHidden()
                            .tint(IndustrialTheme.signalOrange)

                            Button(role: .destructive) {
                                store.deleteBlockedWebsite(id: site.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                        }
                        .padding(10)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }

                Toggle("在 Safari 攔截網站時自動喚起 Phonebia 警報", isOn: Binding(
                    get: { store.state.safariAutoTriggerAlarm },
                    set: { store.setSafariAutoTriggerAlarm($0) }
                ))
                .font(.caption)
                .tint(IndustrialTheme.signalOrange)

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    if let syncURL = SafariSyncBuilder.makeSyncURL(from: store.state) {
                        openURL(syncURL)
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                        Text("同步規則到 Safari 延伸功能")
                        Spacer()
                        if let synced = store.state.lastSafariSyncedAt {
                            Text(synced.formatted(date: .omitted, time: .shortened))
                                .font(IndustrialTheme.mono(10))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.signalOrange))

                Text("開啟方式：iPhone「設定」→「App」→「Safari」→「延伸功能」→ 開啟「Phonebia 網站防線」並允許「所有網站」。也可在 Safari 網址列點拼圖圖示直接增減網站。")
                    .font(.caption2)
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
    }

    private var schedulesSection: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeaderTag("SCHED", title: "禁止開啟時段排程")
                    Button {
                        showNewSchedule = true
                    } label: {
                        Text("+ 新增時段")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                }

                ForEach(store.state.schedules) { rule in
                    let isLocked = rule.isLockedIn()
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(rule.title)
                                        .font(IndustrialTheme.display(16, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                    if isLocked {
                                        Label("已鎖定防作弊", systemImage: "lock.shield.fill")
                                            .font(IndustrialTheme.mono(10, weight: .bold))
                                            .foregroundStyle(IndustrialTheme.cautionAmber)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(IndustrialTheme.cautionAmber.opacity(0.16))
                                            .clipShape(RoundedRectangle(cornerRadius: 5))
                                    }
                                }
                                Text("\(rule.formattedTimeRange)  ·  \(rule.formattedWeekdays)")
                                    .font(IndustrialTheme.mono(12, weight: .medium))
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { rule.isEnabled },
                                set: { _ in
                                    if !store.toggleSchedule(id: rule.id) {
                                        HapticAlarmEngine.shared.playWarningBump()
                                        lockErrorAlert = true
                                    } else {
                                        HapticAlarmEngine.shared.playHardwareClick()
                                    }
                                }
                            ))
                            .labelsHidden()
                            .tint(IndustrialTheme.signalOrange)
                        }

                        ScheduleTimelineStrip(rule: rule)

                        HStack(spacing: 10) {
                            Button("編輯時段") {
                                editingSchedule = rule
                            }
                            .font(IndustrialTheme.mono(11, weight: .semibold))
                            .foregroundStyle(IndustrialTheme.inkPrimary)

                            if !isLocked {
                                Menu("防作弊鎖定") {
                                    Button("鎖定 6 小時（今晚防偷改）") {
                                        _ = store.lockSchedule(id: rule.id, hours: 6)
                                    }
                                    Button("鎖定 12 小時") {
                                        _ = store.lockSchedule(id: rule.id, hours: 12)
                                    }
                                    Button("鎖定 24 小時") {
                                        _ = store.lockSchedule(id: rule.id, hours: 24)
                                    }
                                }
                                .font(IndustrialTheme.mono(11, weight: .semibold))
                                .foregroundStyle(IndustrialTheme.cautionAmber)
                            } else if let until = rule.lockInUntil {
                                Text("鎖定至 \(until.formatted(date: .omitted, time: .shortened))")
                                    .font(IndustrialTheme.mono(10, weight: .medium))
                                    .foregroundStyle(IndustrialTheme.cautionAmber)
                            }

                            Spacer()

                            Button(role: .destructive) {
                                if !store.deleteSchedule(id: rule.id) {
                                    lockErrorAlert = true
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(isLocked ? IndustrialTheme.hairline : IndustrialTheme.inkSecondary)
                            }
                        }
                    }
                    .padding(12)
                    .background(IndustrialTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func appEnforcementStatus(for app: MonitoredApp) -> (label: String, color: Color) {
        if !app.isEnabled {
            return ("開關已關閉・不會攔截", IndustrialTheme.inkSecondary)
        }
        if !store.hasAnyShortcutSetup && !app.shortcutConfigured {
            return ("開關已開，但尚未連動捷徑", IndustrialTheme.cautionAmber)
        }
        let decision = RuleEngine.evaluate(appID: app.id, in: store.state, at: Date())
        switch decision {
        case .blocked(let reason, _):
            return ("封鎖生效中 · \(reason.title)", IndustrialTheme.signalOrange)
        case .allowed(let reason):
            switch reason {
            case .activeCall:
                return ("通話中自動放行", IndustrialTheme.safeEmerald)
            case .emergencyPass:
                return ("緊急通行證放行中", IndustrialTheme.silentCyan)
            case .outsideRestrictedHours:
                return ("已連動就緒 · 目前為開放時段", IndustrialTheme.safeEmerald)
            case .notMonitored:
                return ("已暫停監控", IndustrialTheme.inkSecondary)
            }
        }
    }
}

public struct ScheduleTimelineStrip: View {
    public let rule: ScheduleRule

    public init(rule: ScheduleRule) {
        self.rule = rule
    }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let startRatio = CGFloat(rule.startMinute) / 1440.0
            let endRatio = CGFloat(rule.endMinute) / 1440.0
            let activeColor = rule.isEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary.opacity(0.4)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(IndustrialTheme.background)
                    .frame(height: 8)

                if !rule.isOvernight {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(activeColor)
                        .frame(width: max(4, (endRatio - startRatio) * w), height: 8)
                        .offset(x: startRatio * w)
                } else {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(activeColor)
                        .frame(width: max(4, endRatio * w), height: 8)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(activeColor)
                        .frame(width: max(4, (1.0 - startRatio) * w), height: 8)
                        .offset(x: startRatio * w)
                }
            }
        }
        .frame(height: 8)
    }
}
