import Charts
import SwiftUI

public struct FilmArchiveInsightsView: View {
    @State private var store = PhonebiaStore.shared
    @State private var showSettingsSheet = false
    @State private var now = Date()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    dailySurpriseProgressCard
                    honestSummaryKPIs
                    hourlyHeatmapCard
                    sevenDayChartCard
                    recentFocusReelsCard
                    honestyLedgerCard
                    recentBreachesCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("影展與洞察")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(CinemaTheme.kodakGold)
                    }
                    .accessibilityLabel("設定")
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                CinemaSettingsSheet()
            }
            .onAppear {
                now = Date()
            }
        }
    }

    // MARK: - Daily Surprise Dual-Cadence Card

    private var dailySurpriseProgressCard: some View {
        let focusCount = RuleEngine.todayFocusSessionCount(in: store.state, at: now)
        let focusMinutes = RuleEngine.todayFocusMinutes(in: store.state, at: now)
        let hour = Calendar.current.component(.hour, from: now)
        let dailiesReady = hour >= 12 && (focusCount > 0 || RuleEngine.todayBlockedCount(in: store.state, at: now) > 0)

        return CelluloidCard(borderColor: CinemaTheme.kodakGold.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader("DARKROOM", title: "每日暗房雙節奏沖洗", trailing: "PHASE 4 READY")

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: "clapperboard.fill")
                                .foregroundStyle(dailiesReady ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                            Text("中午場記板毛片")
                                .font(CinemaTheme.rounded(13, weight: .bold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                        }
                        Text(dailiesReady ? "今日上午已達標（可於 Phase 4 領取毛片卡）" : "12:00 後且今日有 1 場開拍或擊退即解鎖")
                            .font(.caption2)
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(CinemaTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: store.state.isTonightPosterSeizedNG ? "seal.fill" : "photo.artframe")
                                .foregroundStyle(store.state.isTonightPosterSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                            Text("夜間暗房海報")
                                .font(CinemaTheme.rounded(13, weight: .bold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                        }
                        Text(store.state.isTonightPosterSeizedNG
                             ? "NG 待補拍封條已上鎖：需完成 L3 贖回才顯影（絕不銷毀）。"
                             : "今日累積 \(focusMinutes) 分鐘鏡頭，晚間結算沖洗 9:16 專屬海報")
                            .font(.caption2)
                            .foregroundStyle(store.state.isTonightPosterSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.silverHalideSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(CinemaTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    // MARK: - Honest Accounting KPIs

    private var honestSummaryKPIs: some View {
        let soberPct = Int(round(RuleEngine.todaySoberRatio(in: store.state, at: now) * 100))
        let todayFocusMin = RuleEngine.todayFocusMinutes(in: store.state, at: now)
        let todayFocusCount = RuleEngine.todayFocusSessionCount(in: store.state, at: now)
        let totalTrackedSeconds = RuleEngine.totalTrackedUsageSeconds(in: store.state)
        let trackedDisplay = store.state.usageRecords.isEmpty
            ? "樣本收集中"
            : "\(max(1, totalTrackedSeconds / 60)) 分鐘"
        let totalBlocked = store.state.breachHistory.filter { $0.outcome.countsAsBlocked }.count
        let streak = RuleEngine.currentStreakDays(in: store.state, at: now)

        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            kpiCard(title: "今日清醒時間佔比", value: "\(soberPct)%", accent: CinemaTheme.kodakGold)
            kpiCard(title: "今日開拍專注", value: "\(todayFocusMin)m · \(todayFocusCount) 場", accent: CinemaTheme.ivoryInk)
            kpiCard(title: "已追蹤受控使用", value: trackedDisplay, accent: IndustrialTheme.silentCyan)
            kpiCard(title: "累計擊退 / 連續", value: "\(totalBlocked) 次 / \(streak) 天", accent: CinemaTheme.orangeAccent)
        }
    }

    private func kpiCard(title: String, value: String, accent: Color) -> some View {
        CelluloidCard(padding: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(CinemaTheme.mono(10, weight: .semibold))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                Text(value)
                    .font(CinemaTheme.mono(19, weight: .bold))
                    .foregroundStyle(accent)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Heatmaps & Charts

    private var hourlyHeatmapCard: some View {
        let buckets = RuleEngine.hourlyBreachHistogram(in: store.state)
        let peak = max(1, buckets.max() ?? 1)

        return CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader("HEATMAP", title: "24 小時片場破戒危險光帶")

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 12), spacing: 6) {
                    ForEach(0..<24, id: \.self) { hour in
                        let count = buckets[hour]
                        let intensity = Double(count) / Double(peak)
                        VStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(count == 0
                                      ? CinemaTheme.elevatedReel
                                      : CinemaTheme.safelightRed.opacity(0.28 + 0.72 * intensity))
                                .frame(height: 22)
                            Text(String(format: "%02d", hour))
                                .font(CinemaTheme.mono(8))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                    }
                }
            }
        }
    }

    private var sevenDayChartCard: some View {
        let stats = RuleEngine.dailyDefenseTrend(days: 7, in: store.state, at: now)
        return CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader("TREND", title: "近 7 日防禦與破防趨勢")

                Chart {
                    ForEach(stats) { item in
                        BarMark(
                            x: .value("日期", item.label),
                            y: .value("擊退", item.blockedCount)
                        )
                        .foregroundStyle(CinemaTheme.kodakGold)
                        .cornerRadius(4)

                        BarMark(
                            x: .value("日期", item.label),
                            y: .value("緊急通行", item.emergencyCount)
                        )
                        .foregroundStyle(CinemaTheme.tealAccent)
                        .cornerRadius(4)
                    }
                }
                .frame(height: 170)

                HStack(spacing: 16) {
                    Label("成功擊退衝動", systemImage: "square.fill")
                        .font(.caption2)
                        .foregroundStyle(CinemaTheme.kodakGold)
                    Label("無聲緊急通行", systemImage: "square.fill")
                        .font(.caption2)
                        .foregroundStyle(CinemaTheme.tealAccent)
                }
            }
        }
    }

    // MARK: - Logs

    private var recentFocusReelsCard: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 10) {
                ReelSectionHeader("REELS", title: "近期殺青專注鏡頭")

                if store.state.completedFocusReels.isEmpty {
                    Text("尚未完成任何開拍場次。前往「今日片場」按下 ACTION 拍攝第一段鏡頭吧。")
                        .font(.subheadline)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                } else {
                    ForEach(store.state.completedFocusReels.prefix(12)) { reel in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(reel.title)
                                    .font(CinemaTheme.serif(15, weight: .bold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                Text("\(reel.durationMinutes) 分鐘 · \(reel.completedNormally ? "完整殺青" : "提前喊卡")")
                                    .font(CinemaTheme.mono(10))
                                    .foregroundStyle(reel.completedNormally ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                            }
                            Spacer()
                            Text(reel.startedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(CinemaTheme.mono(10))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        .padding(10)
                        .background(CinemaTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }
            }
        }
    }

    private var honestyLedgerCard: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader("LEDGER", title: "緊急通行誠實帳本", trailing: "自我審計紀錄")

                if store.state.emergencyLogs.isEmpty {
                    Text("目前尚無緊急通行紀錄，紀律表現極佳。")
                        .font(.subheadline)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                } else {
                    ForEach(store.state.emergencyLogs.prefix(20)) { log in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(log.appName)
                                    .font(CinemaTheme.rounded(14, weight: .bold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                if log.fromActiveBreach {
                                    Text("攔截轉入")
                                        .font(CinemaTheme.mono(9, weight: .bold))
                                        .foregroundStyle(CinemaTheme.safelightRed)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(CinemaTheme.safelightRed.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                if log.isInstantShortPass {
                                    Text("極速")
                                        .font(CinemaTheme.mono(9, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.silentCyan)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(IndustrialTheme.silentCyan.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                if log.wasOverQuota {
                                    Text("超額")
                                        .font(CinemaTheme.mono(9, weight: .bold))
                                        .foregroundStyle(CinemaTheme.hazardAmber)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(CinemaTheme.hazardAmber.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                Spacer()
                                Text(log.timestamp.formatted(date: .abbreviated, time: .shortened))
                                    .font(CinemaTheme.mono(10))
                                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            }
                            Text("理由：\(log.reason)（放行 \(log.durationMinutes) 分鐘 / 等待 \(log.cooldownWaitedSeconds) 秒）")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        .padding(10)
                        .background(CinemaTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }
            }
        }
    }

    private var recentBreachesCard: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 10) {
                ReelSectionHeader("LOG", title: "近期警報攔截紀錄")

                if store.state.breachHistory.isEmpty {
                    Text("尚未觸發任何警報攔截。")
                        .font(.subheadline)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                } else {
                    ForEach(store.state.breachHistory.prefix(15)) { event in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(event.appName) · \(event.outcome.displayName)")
                                    .font(CinemaTheme.rounded(14, weight: .bold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                Text("\(event.ruleTitle) · 曝光 \(event.exposureSeconds)s")
                                    .font(CinemaTheme.mono(10))
                                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            }
                            Spacer()
                            Text(event.triggeredAt.formatted(date: .omitted, time: .shortened))
                                .font(CinemaTheme.mono(11))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        .padding(9)
                        .background(CinemaTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }
}

public struct CinemaSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var showPasscodeSetup = false
    @State private var showClearConfirm = false
    @State private var birthYearSelection: Int = 2002

    public init() {}

    public var body: some View {
        let info = store.signatureExpirationInfo()
        let daysLeft = ProvisioningProfileReader.daysRemaining(until: info.expirationDate)

        NavigationStack {
            Form {
                Section("SideStore 側載簽章狀態") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("剩餘 \(daysLeft) 天（\(info.expirationDate.formatted(date: .abbreviated, time: .shortened))）")
                                .font(CinemaTheme.rounded(15, weight: .bold))
                                .foregroundStyle(daysLeft <= 2 ? CinemaTheme.hazardAmber : CinemaTheme.kodakGold)
                            Text(info.isFromEmbeddedProfile ? "已自動解析內嵌簽章描述檔" : "模擬器或無描述檔（採 7 天預設估算）")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        if !info.isFromEmbeddedProfile {
                            Button("我剛續簽") {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                store.markResignedNow()
                                NotificationService.shared.scheduleSideStoreResignReminder(
                                    expirationDate: store.signatureExpirationInfo().expirationDate
                                )
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                Section("人生 4000 週膠捲設定") {
                    Picker("出生年份", selection: $birthYearSelection) {
                        ForEach(1955...2018, id: \.self) { year in
                            Text("\(String(year)) 年").tag(year)
                        }
                    }
                    Button("儲存出生年份") {
                        store.updateUserBirthYear(birthYearSelection)
                        HapticAlarmEngine.shared.playSuccessPulse()
                    }
                }

                Section("系統整合與安全") {
                    Button {
                        dismiss()
                        router.presentOnboardingWizard = true
                    } label: {
                        Label("iOS 捷徑自動化設定與狀態檢查", systemImage: "bolt.shield.fill")
                    }

                    Button {
                        showPasscodeSetup = true
                    } label: {
                        Label(
                            store.state.settingsLockEnabled ? "管理設定保護密碼（已啟用）" : "設定防手滑保護密碼（PIN）",
                            systemImage: store.state.settingsLockEnabled ? "lock.fill" : "lock.open"
                        )
                    }
                }

                Section("資料管理") {
                    Button("清除所有歷史紀錄與帳本", role: .destructive) {
                        showClearConfirm = true
                    }
                }
            }
            .navigationTitle("片場設定與系統資訊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .onAppear {
                if let saved = store.state.cinemaProfile.userBirthYear {
                    birthYearSelection = saved
                }
            }
            .sheet(isPresented: $showPasscodeSetup) {
                PasscodeSetupSheet()
            }
            .confirmationDialog("確定清除所有歷史攔截、開拍紀錄與帳本？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清除紀錄", role: .destructive) {
                    store.clearAnalyticsHistory()
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}
