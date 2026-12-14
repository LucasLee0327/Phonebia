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
    @State private var showCallKitDetails = false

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
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                        }
                        .cinemaScrollEdgeSafe()
                    }
                }
                .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
                .navigationTitle("封鎖規則與名單")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            showPasscodeSetup = true
                        } label: {
                            Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                                .symbolRenderingMode(.monochrome)
                                .foregroundStyle(store.state.settingsLockEnabled ? CinemaTheme.kodakGold : CinemaTheme.ivoryInk.opacity(0.85))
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
                                Image(systemName: "plus")
                                    .symbolRenderingMode(.monochrome)
                                    .foregroundStyle(CinemaTheme.ivoryInk)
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
        VStack(alignment: .leading, spacing: 24) {
            if mode == .all || mode == .appsAndWebsites {
                if let banner = store.statusBannerMessage {
                    syncToastBanner(banner)
                }
                automationConnectionBanner
                EditorialRule()
                callBypassSection
                EditorialRule()
                monitoredAppsSection
                EditorialRule()
                blockedWebsitesSection
            }
            if mode == .all || mode == .schedules {
                if mode == .schedules {
                    quickLockControlSection
                    EditorialRule()
                }
                schedulesSection
            }
        }
    }

    private var quickLockControlSection: some View {
        let activeQL = store.state.quickLock?.endsAt ?? .distantPast > Date()
        return VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader("QUICK LOCK", title: "即時專注鎖定")
            Text(activeQL ? "目前正處於即時專注鎖定中，所有受控 App 均已強制警戒。" : "需要立即封鎖所有受控 App 一段時間？可直接啟動即時鎖定。")
                .font(CinemaTheme.body(13, weight: .regular))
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
                    Image(systemName: activeQL ? "lock.open" : "lock")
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

    private func syncToastBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(CinemaTheme.patinaGreen)
            Text(message)
                .font(CinemaTheme.body(13, weight: .medium))
                .foregroundStyle(CinemaTheme.ivoryInk)
            Spacer()
            Button {
                store.statusBannerMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            }
        }
        .padding(12)
        .background(CinemaTheme.patinaGreen.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var automationConnectionBanner: some View {
        let isReady = store.hasAnyShortcutSetup
        let health = store.shortcutHealthStatus()
        let staleDays: Int? = {
            if case .staleNeedsCheck(let days) = health { return days }
            return nil
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                StatusLED(
                    color: (isReady && staleDays == nil) ? CinemaTheme.patinaGreen : CinemaTheme.kodakGold,
                    pulsing: !isReady || staleDays != nil,
                    size: 7
                )
                Text(
                    !isReady
                    ? "ACTION REQUIRED · 尚未連動 iOS 捷徑"
                    : (staleDays != nil
                       ? "CHECKUP · 已 \(staleDays!) 天未收到捷徑心跳"
                       : "SHORTCUT ARMED · 通用自動攔截已連動")
                )
                .font(CinemaTheme.eyebrow(10, weight: .bold))
                .foregroundStyle((isReady && staleDays == nil) ? CinemaTheme.patinaGreen : CinemaTheme.kodakGold)
                .tracking(1.1)
            }

            if !isReady {
                Text("側載版本需透過全機唯一 1 條 iOS「捷徑自動化」監聽開啟 App，完成後下方開關即即時生效。")
                    .font(CinemaTheme.body(13, weight: .regular))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .lineSpacing(3)
            } else if let staleDays {
                Text("距離上次收到捷徑觸發心跳已超過 \(staleDays) 天；若系統更新或關閉了自動化，建議進行實機心跳驗證。")
                    .font(CinemaTheme.body(13, weight: .regular))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .lineSpacing(3)
            }

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                router.presentOnboardingWizard = true
            } label: {
                HStack {
                    Text(
                        !isReady
                        ? "60 秒完成唯一 1 條通用捷徑設定"
                        : (staleDays != nil ? "開啟捷徑精靈驗證實機心跳" : "檢查通用捷徑與最近觸發狀態")
                    )
                    .font(CinemaTheme.body(14, weight: .semibold))
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(isReady ? CinemaTheme.ivoryInk : CinemaTheme.cinemaObsidian)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(isReady ? CinemaTheme.celluloidSurface : CinemaTheme.kodakGold)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isReady ? CinemaTheme.hairline : Color.clear, lineWidth: 0.6)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var callBypassSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(
                "CALLKIT BYPASS",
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
            .font(CinemaTheme.body(15, weight: .medium))
            .foregroundStyle(CinemaTheme.ivoryInk)
            .tint(CinemaTheme.patinaGreen)

            DisclosureGroup("技術原理與 LINE 通話整合建議", isExpanded: $showCallKitDetails) {
                Text("透過系統 CallKit 與語音通話音訊路由偵測，適用於電話、FaceTime、LINE、Messenger、WhatsApp 與 Discord。建議保持 LINE「設定 → 通話 → 整合 iPhone 通話功能」開啟，接聽來電時即不會誤觸封鎖。")
                    .font(CinemaTheme.body(12, weight: .regular))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .lineSpacing(3)
                    .padding(.top, 4)
            }
            .font(CinemaTheme.body(12, weight: .medium))
            .foregroundStyle(CinemaTheme.silverHalideSecondary)
            .tint(CinemaTheme.silverHalideSecondary)
        }
    }

    private var monitoredAppsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                EditorialSectionHeader("MONITORED APPS", title: "受控 App 清單")
                Button {
                    showAddApp = true
                } label: {
                    Text("+ 選擇 App")
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }
                .fixedSize()
            }

            if store.state.monitoredApps.isEmpty {
                Text("尚未加入任何受控 App，點擊「+ 選擇 App」即可新增。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(store.state.monitoredApps) { app in
                        let status = appEnforcementStatus(for: app)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 12) {
                                MonitoredAppMonogramBadge(name: app.name, isEnabled: app.isEnabled)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(app.name)
                                        .font(CinemaTheme.body(15, weight: .semibold))
                                        .foregroundStyle(CinemaTheme.ivoryInk)
                                        .lineLimit(1)
                                    Text(status.label)
                                        .font(CinemaTheme.body(12, weight: .regular))
                                        .foregroundStyle(status.color)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer(minLength: 8)

                                Toggle("", isOn: Binding(
                                    get: { app.isEnabled },
                                    set: { _ in
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        store.toggleAppEnabled(id: app.id)
                                    }
                                ))
                                .labelsHidden()
                                .tint(CinemaTheme.kodakGold)
                            }

                            HStack(spacing: 12) {
                                Spacer().frame(width: 46)

                                Menu {
                                    Button("標準（允許短暫緩衝）") {
                                        var copy = app
                                        copy.strictness = .standard
                                        store.updateMonitoredApp(copy)
                                    }
                                    Button("極嚴格（零容忍立即響鈴）") {
                                        var copy = app
                                        copy.strictness = .strict
                                        store.updateMonitoredApp(copy)
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(app.strictness == .strict ? "嚴格度：極嚴格" : "嚴格度：標準")
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption2)
                                    }
                                    .font(CinemaTheme.body(11, weight: .medium))
                                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(CinemaTheme.celluloidSurface)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().strokeBorder(CinemaTheme.hairline, lineWidth: 0.5))
                                }
                                .fixedSize()

                                Spacer()

                                Button(role: .destructive) {
                                    store.deleteMonitoredApp(id: app.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(CinemaTheme.silverHalideSecondary.opacity(0.8))
                                }
                            }
                        }
                        .padding(.vertical, 12)
                        EditorialRule()
                    }
                }
            }
        }
    }

    private var blockedWebsitesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                EditorialSectionHeader("SAFARI SHIELD", title: "特定網站封鎖")
                Button {
                    showAddWebsite = true
                } label: {
                    Text("+ 新增網站")
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }
                .fixedSize()
            }

            if store.state.blockedWebsites.isEmpty {
                Text("可封鎖特定網域（例如 facebook.com、youtube.com、dcard.tw）。在 Safari 開啟被鎖網站時將立即擋下頁面並觸發警報。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .lineSpacing(3)
            } else {
                ForEach(store.state.blockedWebsites) { site in
                    HStack(spacing: 10) {
                        MonitoredAppMonogramBadge(name: site.displayName, isEnabled: site.isEnabled)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(site.displayName)
                                .font(CinemaTheme.body(15, weight: .semibold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text("\(site.domain) · \(site.isEnabled ? (site.alwaysBlock ? "24H 永遠鎖" : "跟隨禁用排程") : "已暫停")")
                                .font(CinemaTheme.body(12))
                                .foregroundStyle(site.isEnabled ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                        }

                        Spacer()

                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.toggleWebsiteAlwaysBlock(id: site.id)
                        } label: {
                            Text(site.alwaysBlock ? "24H" : "排程")
                                .font(CinemaTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(site.alwaysBlock ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(site.alwaysBlock ? CinemaTheme.safelightRed : CinemaTheme.celluloidSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(CinemaTheme.hairline, lineWidth: 0.5))
                        }
                        .buttonStyle(.plain)
                        .fixedSize()

                        Toggle("", isOn: Binding(
                            get: { site.isEnabled },
                            set: { _ in
                                HapticAlarmEngine.shared.playHardwareClick()
                                store.toggleWebsiteEnabled(id: site.id)
                            }
                        ))
                        .labelsHidden()
                        .tint(CinemaTheme.kodakGold)

                        Button(role: .destructive) {
                            store.deleteBlockedWebsite(id: site.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                    }
                    .padding(.vertical, 10)
                    EditorialRule()
                }
            }

            Toggle("在 Safari 攔截網站時自動喚起警報", isOn: Binding(
                get: { store.state.safariAutoTriggerAlarm },
                set: { store.setSafariAutoTriggerAlarm($0) }
            ))
            .font(CinemaTheme.body(14, weight: .regular))
            .foregroundStyle(CinemaTheme.ivoryInk)
            .tint(CinemaTheme.kodakGold)

            Button {
                HapticAlarmEngine.shared.playSuccessPulse()
                if let syncURL = SafariSyncBuilder.makeSyncURL(from: store.state) {
                    openURL(syncURL)
                }
            } label: {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("同步規則到 Safari 延伸功能")
                    Spacer()
                    if let synced = store.state.lastSafariSyncedAt {
                        Text(synced.formatted(date: .omitted, time: .shortened))
                            .font(CinemaTheme.numeric(11))
                    }
                }
                .font(CinemaTheme.body(14, weight: .semibold))
                .foregroundStyle(CinemaTheme.ivoryInk)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(CinemaTheme.celluloidSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))
            }
            .buttonStyle(.plain)

            Text("開啟路徑：iPhone「設定」→「App」→「Safari」→「延伸功能」→ 開啟「Phonebia 網站防線」。")
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
        }
    }

    private var schedulesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                EditorialSectionHeader("SCHEDULES", title: "禁止開啟時段排程")
                Button {
                    showNewSchedule = true
                } label: {
                    Text("+ 新增時段")
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }
                .fixedSize()
            }

            ForEach(store.state.schedules) { rule in
                let isLocked = rule.isLockedIn()
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(rule.title)
                                    .font(CinemaTheme.body(16, weight: .semibold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                if isLocked {
                                    Label("防作弊鎖定", systemImage: "lock.shield")
                                        .font(CinemaTheme.body(10, weight: .semibold))
                                        .foregroundStyle(CinemaTheme.kodakGold)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(CinemaTheme.kodakGold.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            Text("\(rule.formattedTimeRange)  ·  \(rule.formattedWeekdays)")
                                .font(CinemaTheme.numeric(12, weight: .medium))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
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
                        .tint(CinemaTheme.kodakGold)
                    }

                    ScheduleTimelineStrip(rule: rule)

                    HStack(spacing: 12) {
                        Button("編輯時段") {
                            editingSchedule = rule
                        }
                        .font(CinemaTheme.body(12, weight: .medium))
                        .foregroundStyle(CinemaTheme.ivoryInk)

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
                            .font(CinemaTheme.body(12, weight: .medium))
                            .foregroundStyle(CinemaTheme.kodakGold)
                        } else if let until = rule.lockInUntil {
                            Text("鎖定至 \(until.formatted(date: .omitted, time: .shortened))")
                                .font(CinemaTheme.numeric(11))
                                .foregroundStyle(CinemaTheme.kodakGold)
                        }

                        Spacer()

                        Button(role: .destructive) {
                            if !store.deleteSchedule(id: rule.id) {
                                lockErrorAlert = true
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(isLocked ? CinemaTheme.hairline : CinemaTheme.silverHalideSecondary)
                        }
                    }
                }
                .padding(.vertical, 10)
                EditorialRule()
            }
        }
    }

    private func appEnforcementStatus(for app: MonitoredApp) -> (label: String, color: Color) {
        if !app.isEnabled {
            return ("開關已關閉 · 不會攔截", CinemaTheme.silverHalideSecondary)
        }
        if !store.hasAnyShortcutSetup && !app.shortcutConfigured {
            return ("已開啟清單 · 尚未連動捷徑", CinemaTheme.kodakGold)
        }
        let decision = RuleEngine.evaluate(appID: app.id, in: store.state, at: Date())
        switch decision {
        case .blocked(let reason, _):
            return ("封鎖生效中 · \(reason.title)", CinemaTheme.kodakGold)
        case .allowed(let reason):
            switch reason {
            case .activeCall:
                return ("通話中自動放行", CinemaTheme.patinaGreen)
            case .emergencyPass:
                return ("緊急通行證放行中", CinemaTheme.patinaGreen)
            case .outsideRestrictedHours:
                return ("已連動就緒 · 目前為開放時段", CinemaTheme.patinaGreen)
            case .notMonitored:
                return ("已暫停監控", CinemaTheme.silverHalideSecondary)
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
            let activeColor = rule.isEnabled ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary.opacity(0.35)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(CinemaTheme.celluloidSurface)
                    .frame(height: 6)

                if !rule.isOvernight {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(activeColor)
                        .frame(width: max(4, (endRatio - startRatio) * w), height: 6)
                        .offset(x: startRatio * w)
                } else {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(activeColor)
                        .frame(width: max(4, endRatio * w), height: 6)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(activeColor)
                        .frame(width: max(4, (1.0 - startRatio) * w), height: 6)
                        .offset(x: startRatio * w)
                }
            }
        }
        .frame(height: 6)
    }
}
