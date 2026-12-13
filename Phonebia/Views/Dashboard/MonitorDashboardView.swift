import Combine
import SwiftUI

public struct MonitorDashboardView: View {
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var coordinator = AlarmCoordinator.shared
    @State private var now = Date()

    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    systemStatusDeck
                    quickActionsRow
                    if !activePasses.isEmpty {
                        activePassesSection
                    }
                    monitoredAppsRack
                    sideloadHealthCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("PHONEBIA")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 6) {
                        StatusLED(color: systemTransition.isCurrentlyRestricted ? IndustrialTheme.signalOrange : IndustrialTheme.safeEmerald)
                        Text("SYS-18")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentOnboardingWizard = true
                    } label: {
                        Label("捷徑精靈", systemImage: "bolt.shield.fill")
                            .font(IndustrialTheme.mono(12, weight: .semibold))
                    }
                }
            }
            .onReceive(timer) { tick in
                now = tick
            }
        }
    }

    private var systemTransition: (isCurrentlyRestricted: Bool, nextChangeDate: Date?, activeTitle: String?) {
        RuleEngine.nextRestrictionTransition(in: store.state, at: now)
    }

    private var activePasses: [EmergencyPass] {
        store.state.activePasses.filter { $0.isActive(at: now) }
    }

    private var systemStatusDeck: some View {
        let transition = systemTransition
        let isRestricted = transition.isCurrentlyRestricted
        let todayBlocked = RuleEngine.todayBlockedCount(in: store.state, at: now)
        let streak = RuleEngine.currentStreakDays(in: store.state, at: now)

        return HardwareCard(
            borderColor: isRestricted
                ? IndustrialTheme.signalOrange.opacity(0.55)
                : IndustrialTheme.hairline
        ) {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeaderTag(
                    "STATUS",
                    title: isRestricted ? "戒嚴警戒中" : "開放自由時段",
                    trailing: transition.activeTitle ?? "SCHEDULE MONITOR"
                )

                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(isRestricted ? "ARMED · 觸發即拉響警報" : "STANDBY · 目前允許開啟")
                            .font(IndustrialTheme.display(20, weight: .bold))
                            .foregroundStyle(isRestricted ? IndustrialTheme.signalOrange : IndustrialTheme.inkPrimary)

                        if let nextDate = transition.nextChangeDate {
                            Text(isRestricted
                                 ? "距離解除還有 \(countdownText(until: nextDate))"
                                 : "下次進入警戒「\(transition.activeTitle ?? "排程")」還有 \(countdownText(until: nextDate))")
                                .font(IndustrialTheme.mono(12, weight: .medium))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        } else {
                            Text("尚未啟用任何時段規則，請至「規則」分頁開啟。")
                                .font(IndustrialTheme.mono(12, weight: .medium))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }
                    Spacer()
                }

                Divider().overlay(IndustrialTheme.hairline)

                HStack(spacing: 12) {
                    metricPill(label: "今日擊退", value: "\(todayBlocked)", accent: IndustrialTheme.signalOrange)
                    metricPill(label: "連續紀律", value: "\(streak) 天", accent: IndustrialTheme.safeEmerald)
                    metricPill(
                        label: "App / 網站",
                        value: "\(store.state.monitoredApps.filter(\.isEnabled).count) / \(store.state.blockedWebsites.filter(\.isEnabled).count)",
                        accent: IndustrialTheme.inkPrimary
                    )
                }
            }
        }
    }

    private func metricPill(label: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(IndustrialTheme.mono(10, weight: .medium))
                .foregroundStyle(IndustrialTheme.inkSecondary)
            Text(value)
                .font(IndustrialTheme.mono(18, weight: .bold))
                .foregroundStyle(accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(IndustrialTheme.elevatedSurface)
        )
    }

    private var quickActionsRow: some View {
        HStack(spacing: 10) {
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                if store.state.quickLock?.endsAt ?? .distantPast > now {
                    store.clearQuickLock()
                } else {
                    router.presentQuickLockSheet = true
                }
            } label: {
                let activeQL = store.state.quickLock?.endsAt ?? .distantPast > now
                HStack(spacing: 8) {
                    Image(systemName: activeQL ? "lock.open.fill" : "lock.fill")
                    Text(activeQL ? "解除即時鎖定" : "即時鎖定")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TactileButtonStyle(
                fill: store.state.quickLock?.endsAt ?? .distantPast > now
                    ? IndustrialTheme.elevatedSurface
                    : IndustrialTheme.signalOrange,
                foreground: store.state.quickLock?.endsAt ?? .distantPast > now
                    ? IndustrialTheme.inkPrimary
                    : .white
            ))

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                router.routeToSilentEmergencyPass(forAppID: nil)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "key.radiowaves.forward")
                    Text("無聲緊急通道")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TactileButtonStyle(
                fill: IndustrialTheme.elevatedSurface,
                foreground: IndustrialTheme.silentCyan
            ))
        }
    }

    private var activePassesSection: some View {
        HardwareCard(borderColor: IndustrialTheme.silentCyan.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("PASS", title: "有效緊急通行證（無警報放行中）")
                ForEach(activePasses) { pass in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(pass.appName)
                                .font(IndustrialTheme.display(16, weight: .bold))
                                .foregroundStyle(IndustrialTheme.inkPrimary)
                            Text("理由：\(pass.reason)")
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(formatRemaining(pass.remainingSeconds(at: now)))
                            .font(IndustrialTheme.mono(15, weight: .bold))
                            .foregroundStyle(IndustrialTheme.silentCyan)

                        if let app = store.findApp(id: pass.appID), let url = app.launchURL {
                            Button("開啟") {
                                openURL(url)
                            }
                            .font(IndustrialTheme.mono(12, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(IndustrialTheme.silentCyan.opacity(0.18))
                            .foregroundStyle(IndustrialTheme.silentCyan)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }

                        Button("結束") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.revokeEmergencyPass(id: pass.id)
                            PassEnforcementService.shared.disarm(forAppID: pass.appID)
                            NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
                        }
                        .font(IndustrialTheme.mono(12, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(IndustrialTheme.signalOrange.opacity(0.18))
                        .foregroundStyle(IndustrialTheme.signalOrange)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .padding(10)
                    .background(IndustrialTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
    }

    private var monitoredAppsRack: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag(
                    "RACK",
                    title: "受控 APP 監控矩陣",
                    trailing: "共 \(store.state.monitoredApps.count) 項"
                )

                if store.state.monitoredApps.isEmpty {
                    Text("尚未加入任何受控 App，請至「規則」分頁新增。")
                        .font(.subheadline)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(store.state.monitoredApps) { app in
                        let decision = RuleEngine.evaluate(appID: app.id, in: store.state, at: now)
                        HStack(spacing: 12) {
                            Image(systemName: app.symbolName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(IndustrialTheme.color(fromHex: app.accentHex))
                                .frame(width: 36, height: 36)
                                .background(IndustrialTheme.elevatedSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(app.name)
                                        .font(IndustrialTheme.display(16, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                    if app.strictness == .strict {
                                        Text("STRICT")
                                            .font(IndustrialTheme.mono(9, weight: .bold))
                                            .foregroundStyle(IndustrialTheme.signalOrange)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(IndustrialTheme.signalOrange.opacity(0.16))
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                    }
                                }
                                Text(statusLabel(for: decision, app: app))
                                    .font(IndustrialTheme.mono(11, weight: .medium))
                                    .foregroundStyle(decision.isBlocked ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                            }

                            Spacer()

                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                coordinator.triggerTestAlarm()
                            } label: {
                                Image(systemName: "bell.and.waves.left.and.right.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                                    .padding(8)
                                    .background(IndustrialTheme.elevatedSurface)
                                    .clipShape(Circle())
                            }
                            .accessibilityLabel("測試 \(app.name) 警報")
                        }
                        .padding(.vertical, 4)
                    }
                }

                Button {
                    router.presentOnboardingWizard = true
                } label: {
                    HStack {
                        Image(systemName: store.hasAnyShortcutSetup ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(store.hasAnyShortcutSetup ? IndustrialTheme.safeEmerald : IndustrialTheme.cautionAmber)
                        Text(store.hasAnyShortcutSetup ? "已連動 1 條通用捷徑 · 查看設定與紀錄" : "尚未連動捷徑：點此 60 秒完成唯一 1 條設定")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(IndustrialTheme.mono(12, weight: .semibold))
                    .foregroundStyle(IndustrialTheme.inkPrimary)
                    .padding(12)
                    .background(IndustrialTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
    }

    private var sideloadHealthCard: some View {
        let daysLeft = store.daysUntilSignatureExpiry(now: now)
        let warn = daysLeft <= 2
        return HardwareCard(borderColor: warn ? IndustrialTheme.cautionAmber.opacity(0.6) : IndustrialTheme.hairline) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("CERT", title: "免費側載 7 天簽章健康度")
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("剩餘 \(daysLeft) 天有效期")
                            .font(IndustrialTheme.display(17, weight: .bold))
                            .foregroundStyle(warn ? IndustrialTheme.cautionAmber : IndustrialTheme.safeEmerald)
                        Text("透過 SideStore 續簽後點右側按鈕重置倒數，第 6 天會主動提醒。")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                    }
                    Spacer()
                    Button("我剛續簽") {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.markResignedNow()
                        NotificationService.shared.scheduleSideStoreResignReminder(from: store.state.lastSignedAt)
                    }
                    .font(IndustrialTheme.mono(12, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(IndustrialTheme.elevatedSurface)
                    .foregroundStyle(IndustrialTheme.inkPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
        }
    }

    private func statusLabel(for decision: AccessDecision, app: MonitoredApp) -> String {
        if !app.isEnabled { return "已手動停用監控" }
        if !store.hasAnyShortcutSetup && !app.shortcutConfigured {
            return "開關已開，但尚未連動通用捷徑（點下方設定）"
        }
        switch decision {
        case .blocked(let reason, _):
            return "封鎖生效中 · \(reason.title)"
        case .allowed(let reason):
            switch reason {
            case .activeCall:
                return "通話中 · 自動放行"
            case .emergencyPass(let pass):
                return "無聲通行證生效 · 剩 \(formatRemaining(pass.remainingSeconds(at: now)))"
            case .outsideRestrictedHours:
                return "開放時段 · 靜默放行"
            case .notMonitored:
                return "未啟用"
            }
        }
    }

    private func countdownText(until target: Date) -> String {
        let total = max(0, Int(target.timeIntervalSince(now)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return "\(h) 小時 \(m) 分"
        }
        return String(format: "%02d:%02d", m, s)
    }

    private func formatRemaining(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}
