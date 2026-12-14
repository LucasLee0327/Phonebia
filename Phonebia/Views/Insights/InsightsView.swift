import Charts
import SwiftUI

public struct InsightsView: View {
    @State private var store = PhonebiaStore.shared
    @State private var showClearConfirm = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryKPIs
                    sevenDayChartCard
                    hourlyHeatmapCard
                    honestyLedgerCard
                    recentBreachesCard
                    sideloadSignatureCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("行為洞察與誠實帳本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
            .confirmationDialog("確定清除所有歷史攔截與帳本紀錄？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清除紀錄", role: .destructive) {
                    store.clearAnalyticsHistory()
                }
                Button("取消", role: .cancel) {}
            }
        }
    }

    private var summaryKPIs: some View {
        let totalBlocked = store.state.breachHistory.filter { $0.outcome.countsAsBlocked }.count
        let totalTrackedSeconds = RuleEngine.totalTrackedUsageSeconds(in: store.state)
        let trackedDisplay = store.state.usageRecords.isEmpty
            ? "樣本收集中"
            : "\(max(1, totalTrackedSeconds / 60)) 分鐘"
        let totalEmergency = store.state.emergencyLogs.count
        let streak = RuleEngine.currentStreakDays(in: store.state)

        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            kpiCard(title: "累計擊退次數", value: "\(totalBlocked)", accent: IndustrialTheme.signalOrange)
            kpiCard(title: "已追蹤使用時長", value: trackedDisplay, accent: IndustrialTheme.safeEmerald)
            kpiCard(title: "連續守戒天數", value: "\(streak) 天", accent: IndustrialTheme.inkPrimary)
            kpiCard(title: "緊急通行申請", value: "\(totalEmergency) 次", accent: IndustrialTheme.silentCyan)
        }
    }

    private func kpiCard(title: String, value: String, accent: Color) -> some View {
        HardwareCard(padding: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(IndustrialTheme.mono(10, weight: .semibold))
                    .foregroundStyle(IndustrialTheme.inkSecondary)
                Text(value)
                    .font(IndustrialTheme.mono(22, weight: .bold))
                    .foregroundStyle(accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var sevenDayChartCard: some View {
        let stats = RuleEngine.dailyDefenseTrend(days: 7, in: store.state)
        return HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag("TREND", title: "近 7 日防禦與破防趨勢")

                Chart {
                    ForEach(stats) { item in
                        BarMark(
                            x: .value("日期", item.label),
                            y: .value("擊退", item.blockedCount)
                        )
                        .foregroundStyle(IndustrialTheme.signalOrange)
                        .cornerRadius(4)

                        BarMark(
                            x: .value("日期", item.label),
                            y: .value("緊急通行", item.emergencyCount)
                        )
                        .foregroundStyle(IndustrialTheme.silentCyan)
                        .cornerRadius(4)
                    }
                }
                .frame(height: 170)

                HStack(spacing: 16) {
                    Label("成功擊退衝動", systemImage: "square.fill")
                        .font(.caption2)
                        .foregroundStyle(IndustrialTheme.signalOrange)
                    Label("無聲緊急通行", systemImage: "square.fill")
                        .font(.caption2)
                        .foregroundStyle(IndustrialTheme.silentCyan)
                }
            }
        }
    }

    private var hourlyHeatmapCard: some View {
        let buckets = RuleEngine.hourlyBreachHistogram(in: store.state)
        let peak = max(1, buckets.max() ?? 1)

        return HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag("HEATMAP", title: "24 小時手癢破戒危險分佈")

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 12), spacing: 6) {
                    ForEach(0..<24, id: \.self) { hour in
                        let count = buckets[hour]
                        let intensity = Double(count) / Double(peak)
                        VStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(count == 0
                                      ? IndustrialTheme.elevatedSurface
                                      : IndustrialTheme.signalOrange.opacity(0.25 + 0.75 * intensity))
                                .frame(height: 22)
                            Text(String(format: "%02d", hour))
                                .font(IndustrialTheme.mono(8))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }
                }
            }
        }
    }

    private var honestyLedgerCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag("LEDGER", title: "緊急通行誠實帳本", trailing: "自我審計紀錄")

                if store.state.emergencyLogs.isEmpty {
                    Text("目前尚無緊急通行紀錄，紀律表現極佳。")
                        .font(.subheadline)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    ForEach(store.state.emergencyLogs.prefix(20)) { log in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(log.appName)
                                    .font(IndustrialTheme.display(14, weight: .bold))
                                if log.isInstantShortPass {
                                    Text("極速")
                                        .font(IndustrialTheme.mono(9, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.silentCyan)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(IndustrialTheme.silentCyan.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                if log.fromActiveBreach {
                                    Text("攔截轉入")
                                        .font(IndustrialTheme.mono(9, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.alertCrimson)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(IndustrialTheme.alertCrimson.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                if log.wasOverQuota {
                                    Text("超額")
                                        .font(IndustrialTheme.mono(9, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.cautionAmber)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(IndustrialTheme.cautionAmber.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                Spacer()
                                Text(log.timestamp.formatted(date: .abbreviated, time: .shortened))
                                    .font(IndustrialTheme.mono(10))
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                            Text("理由：\(log.reason)（放行 \(log.durationMinutes) 分鐘 / 等待 \(log.cooldownWaitedSeconds) 秒）")
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                        .padding(10)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }
            }
        }
    }

    private var recentBreachesCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("LOG", title: "近期警報攔截紀錄")

                if store.state.breachHistory.isEmpty {
                    Text("尚未觸發任何警報攔截。")
                        .font(.subheadline)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    ForEach(store.state.breachHistory.prefix(15)) { event in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(event.appName) · \(event.outcome.displayName)")
                                    .font(IndustrialTheme.display(14, weight: .bold))
                                Text("\(event.ruleTitle) · 曝光 \(event.exposureSeconds)s")
                                    .font(IndustrialTheme.mono(10))
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                            Spacer()
                            Text(event.triggeredAt.formatted(date: .omitted, time: .shortened))
                                .font(IndustrialTheme.mono(11))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                        .padding(9)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    private var sideloadSignatureCard: some View {
        let now = Date()
        let info = store.signatureExpirationInfo()
        let daysLeft = ProvisioningProfileReader.daysRemaining(until: info.expirationDate, now: now)
        let warn = daysLeft <= 2
        return HardwareCard(borderColor: warn ? IndustrialTheme.cautionAmber.opacity(0.6) : IndustrialTheme.hairline) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("CERT", title: "SideStore 側載簽章健康度")
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("剩餘 \(daysLeft) 天（到期：\(info.expirationDate.formatted(date: .abbreviated, time: .shortened))）")
                            .font(IndustrialTheme.display(15, weight: .bold))
                            .foregroundStyle(warn ? IndustrialTheme.cautionAmber : IndustrialTheme.safeEmerald)
                        Text(info.isFromEmbeddedProfile
                             ? "自動讀取簽章描述檔，到期前 24 小時將主動提醒續簽。"
                             : "預設 7 天估算（模擬器或無描述檔），續簽後可點右側重設。")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                    }
                    Spacer()
                    if !info.isFromEmbeddedProfile {
                        Button("我剛續簽") {
                            HapticAlarmEngine.shared.playSuccessPulse()
                            store.markResignedNow()
                            let updated = store.signatureExpirationInfo()
                            NotificationService.shared.scheduleSideStoreResignReminder(
                                expirationDate: updated.expirationDate
                            )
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
    }
}
