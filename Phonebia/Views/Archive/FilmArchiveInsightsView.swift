import Charts
import SwiftUI

public struct FilmArchiveInsightsView: View {
    @State private var store = PhonebiaStore.shared
    @State private var showSettingsSheet = false
    @State private var selectedPoster: CinemaPoster?
    @State private var now = Date()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    dailySurpriseProgressCard
                    posterGallerySection
                    unlockedStylesSection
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
            .sheet(item: $selectedPoster) { poster in
                PosterDetailView(poster: poster)
            }
            .onAppear {
                now = Date()
                _ = store.refreshUnlockedPosterStyles(at: now)
            }
        }
    }

    // MARK: - Daily Surprise Dual-Cadence Card

    private var dailySurpriseProgressCard: some View {
        let todayKey = PosterEngine.dayKey(for: now)
        let todayDailies = store.state.cinemaArchive.dailiesCards.first { $0.dayKey == todayKey }
        let canClaim = PosterEngine.canClaimDailies(in: store.state, at: now)
        let todayPoster = store.state.cinemaArchive.posters.first { $0.dayKey == todayKey }
        let focusMinutes = RuleEngine.todayFocusMinutes(in: store.state, at: now)

        return CelluloidCard(borderColor: CinemaTheme.kodakGold.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 14) {
                ReelSectionHeader("DARKROOM", title: "每日暗房雙節奏沖洗", trailing: todayKey)

                // 1) Midday Dailies Card
                if let todayDailies {
                    DailiesCardView(card: todayDailies)
                } else if canClaim {
                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        _ = store.claimTodayDailiesCard(at: now)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "clapperboard.fill")
                            Text("領取今日「場記板毛片卡」")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle())
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "clapperboard")
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        Text("中午場記板毛片卡：12:00 後且今日完成 1 場開拍或擊退 1 次誘惑即可領取。")
                            .font(.caption)
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CinemaTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                // 2) Nightly Poster Action
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: store.state.isTonightPosterSeizedNG ? "seal.fill" : "photo.artframe")
                            .foregroundStyle(store.state.isTonightPosterSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                        Text(store.state.isTonightPosterSeizedNG
                             ? "今晚海報已被蓋上「NG 待補拍」紅封條，須完成 L3 贖回才顯影。"
                             : "今晚暗房沖洗海報（累積 \(focusMinutes) 分鐘鏡頭）")
                            .font(.caption)
                            .foregroundStyle(store.state.isTonightPosterSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.ivoryInk)
                    }

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        let poster = store.developTonightPoster(at: now)
                        selectedPoster = poster
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "wand.and.stars")
                            Text(todayPoster == nil ? "沖洗今晚 9:16 專屬電影海報" : "重新檢視／切換今晚海報版式")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle(
                        fill: store.state.isTonightPosterSeizedNG ? CinemaTheme.elevatedReel : CinemaTheme.kodakGold,
                        foreground: store.state.isTonightPosterSeizedNG ? CinemaTheme.ivoryInk : CinemaTheme.cinemaObsidian
                    ))
                }
            }
        }
    }

    private var posterGallerySection: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader(
                    "FESTIVAL",
                    title: "年度影展海報牆",
                    trailing: "共 \(store.state.cinemaArchive.posters.count) 張"
                )

                if store.state.cinemaArchive.posters.isEmpty {
                    Text("尚未沖洗任何電影海報。點擊上方「沖洗今晚 9:16 專屬電影海報」開啟第一張收藏。")
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(store.state.cinemaArchive.posters) { poster in
                                Button {
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    selectedPoster = poster
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        PosterCanvasView(poster: poster)
                                            .frame(width: 132)
                                        Text(poster.title)
                                            .font(CinemaTheme.serif(12, weight: .bold))
                                            .foregroundStyle(CinemaTheme.ivoryInk)
                                            .lineLimit(1)
                                            .frame(width: 132, alignment: .leading)
                                        Text("\(poster.dayKey) · \(poster.genreStyle.displayName)")
                                            .font(CinemaTheme.mono(9))
                                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                            .lineLimit(1)
                                            .frame(width: 132, alignment: .leading)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    private var unlockedStylesSection: some View {
        let unlocked = PosterEngine.evaluateUnlockedStyles(in: store.state, at: now)
        return CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader(
                    "GENRES",
                    title: "暗房流派收藏櫃",
                    trailing: "\(unlocked.count) / \(PosterGenreStyle.allCases.count)"
                )

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(PosterGenreStyle.allCases) { style in
                        let isUnlocked = unlocked.contains(style)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Circle()
                                    .fill(CinemaTheme.color(fromHex: style.accentHex))
                                    .frame(width: 10, height: 10)
                                Text(style.displayName)
                                    .font(CinemaTheme.rounded(12, weight: .bold))
                                    .foregroundStyle(isUnlocked ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: isUnlocked ? "checkmark.seal.fill" : "lock.fill")
                                    .font(.caption2)
                                    .foregroundStyle(isUnlocked ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                            }
                            Text(style.unlockRequirement)
                                .font(.caption2)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                .lineLimit(2)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, minHeight: 68, alignment: .topLeading)
                        .background(CinemaTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(isUnlocked ? CinemaTheme.kodakGold.opacity(0.35) : Color.clear, lineWidth: 1)
                        )
                    }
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
