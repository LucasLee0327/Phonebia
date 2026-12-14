import Charts
import SwiftUI

public struct FilmArchiveInsightsView: View {
    public init() {}

    public var body: some View {
        FestivalGalleryView()
    }
}

private struct LegacyFilmArchiveUnusedView: View {
    @State private var store = PhonebiaStore.shared
    @State private var showSettingsSheet = false
    @State private var selectedPoster: CinemaPoster?
    @State private var now = Date()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    featuredTonightHero
                    EditorialRule()
                    posterGallerySection
                    EditorialRule()
                    dailyDailiesSection
                    EditorialRule()
                    unlockedStylesSection
                    EditorialRule()
                    honestSummaryKPIs
                    EditorialRule()
                    hourlyHeatmapSection
                    EditorialRule()
                    sevenDayChartSection
                    EditorialRule()
                    recentFocusReelsSection
                    EditorialRule()
                    honestyLedgerSection
                    EditorialRule()
                    recentBreachesSection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .cinemaScrollEdgeSafe()
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("影展與洞察")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.88))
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

    // MARK: - Works-First Hero (Tonight's Featured Poster First!)

    private var featuredTonightHero: some View {
        let todayKey = PosterEngine.dayKey(for: now)
        let previewPoster = store.state.cinemaArchive.posters.first { $0.dayKey == todayKey }
            ?? store.state.cinemaArchive.posters.first
            ?? PosterEngine.generateNightlyPoster(in: store.state, at: now)
        let focusMinutes = RuleEngine.todayFocusMinutes(in: store.state, at: now)

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "TONIGHT FEATURE",
                title: "今日映演海報",
                trailing: "\(previewPoster.rarity.editionCode) · \(previewPoster.rarity.displayName)"
            )

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                let developed = store.developTonightPoster(at: now)
                selectedPoster = developed
            } label: {
                PosterCanvasView(poster: previewPoster, mode: .detailPreview)
                    .frame(maxWidth: 268)
                    .shadow(color: Color.black.opacity(0.6), radius: 20, y: 10)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(previewPoster.title)
                        .font(CinemaTheme.editorialSerif(18, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                    Text(
                        store.state.isTonightPosterSeizedNG
                        ? "因 L3 破戒蓋上 NG 封條，完成贖回後永久顯影。"
                        : "今日累積 \(focusMinutes) 分鐘深度片場時間"
                    )
                    .font(CinemaTheme.body(12))
                    .foregroundStyle(store.state.isTonightPosterSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.silverHalideSecondary)
                }

                Spacer()

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    let poster = store.developTonightPoster(at: now)
                    selectedPoster = poster
                } label: {
                    Text("顯影 / 切換")
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(CinemaTheme.kodakGold)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize()
            }
        }
    }

    // MARK: - Festival Poster Gallery

    private var posterGallerySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "FESTIVAL ARCHIVE",
                title: "影展海報收藏牆",
                trailing: "共 \(store.state.cinemaArchive.posters.count) 張"
            )

            if store.state.cinemaArchive.posters.isEmpty {
                Text("尚未沖洗任何電影海報。點擊上方「顯影 / 切換」開啟第一張典藏作品。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(store.state.cinemaArchive.posters) { poster in
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedPoster = poster
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    PosterCanvasView(poster: poster, mode: .galleryThumbnail)
                                        .frame(width: 136)
                                    Text(poster.title)
                                        .font(CinemaTheme.editorialSerif(13, weight: .bold))
                                        .foregroundStyle(CinemaTheme.ivoryInk)
                                        .lineLimit(1)
                                        .frame(width: 136, alignment: .leading)
                                    Text("\(poster.rarity.displayName) · \(poster.genreStyle.displayName)")
                                        .font(CinemaTheme.body(11))
                                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                        .lineLimit(1)
                                        .frame(width: 136, alignment: .leading)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Midday Dailies Card

    private var dailyDailiesSection: some View {
        let todayKey = PosterEngine.dayKey(for: now)
        let todayDailies = store.state.cinemaArchive.dailiesCards.first { $0.dayKey == todayKey }
        let canClaim = PosterEngine.canClaimDailies(in: store.state, at: now)

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("DAILIES", title: "午間場記板毛片卡", trailing: todayKey)

            if let todayDailies {
                DailiesCardView(card: todayDailies)
            } else if canClaim {
                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    _ = store.claimTodayDailiesCard(at: now)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "clapperboard")
                        Text("領取今日「場記板毛片卡」")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())
            } else {
                Text("12:00 後且今日完成 1 場開拍或擊退 1 次誘惑，即可在暗房領取午間場記板毛片卡。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .lineSpacing(3)
            }
        }
    }

    // MARK: - Rarity & Genre Collection Cabinet

    private var unlockedStylesSection: some View {
        let unlocked = PosterEngine.evaluateUnlockedStyles(in: store.state, at: now)
        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "GENRES",
                title: "暗房流派典藏櫃",
                trailing: "\(unlocked.count) / \(PosterGenreStyle.allCases.count)"
            )

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(PosterGenreStyle.allCases) { style in
                    let isUnlocked = unlocked.contains(style)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(CinemaTheme.color(fromHex: style.accentHex))
                                .frame(width: 8, height: 8)
                            Text(style.displayName)
                                .font(CinemaTheme.body(13, weight: .semibold))
                                .foregroundStyle(isUnlocked ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: isUnlocked ? "checkmark.circle.fill" : "lock")
                                .font(.caption2)
                                .foregroundStyle(isUnlocked ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                        }
                        Text(style.unlockRequirement)
                            .font(CinemaTheme.body(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .lineLimit(2)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
                    .background(CinemaTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(isUnlocked ? CinemaTheme.kodakGold.opacity(0.32) : CinemaTheme.hairline, lineWidth: 0.6)
                    )
                }
            }
        }
    }

    // MARK: - Honest Accounting KPIs (Borderless Grid)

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

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("HONEST LEDGER", title: "今日清醒指標")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                kpiColumn(title: "今日清醒時間佔比", value: "\(soberPct)%", accent: CinemaTheme.kodakGold)
                kpiColumn(title: "今日開拍專注", value: "\(todayFocusMin)m · \(todayFocusCount) 場", accent: CinemaTheme.ivoryInk)
                kpiColumn(title: "已追蹤受控使用", value: trackedDisplay, accent: CinemaTheme.patinaGreen)
                kpiColumn(title: "累計擊退 / 連續", value: "\(totalBlocked) 次 / \(streak) 天", accent: CinemaTheme.ivoryInk)
            }
        }
    }

    private func kpiColumn(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Text(value)
                .font(CinemaTheme.numeric(20, weight: .semibold))
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Heatmaps & Charts

    private var hourlyHeatmapSection: some View {
        let buckets = RuleEngine.hourlyBreachHistogram(in: store.state)
        let peak = max(1, buckets.max() ?? 1)

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("HEATMAP", title: "24 小時片場破戒危險光帶")

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 12), spacing: 6) {
                ForEach(0..<24, id: \.self) { hour in
                    let count = buckets[hour]
                    let intensity = Double(count) / Double(peak)
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(count == 0
                                  ? CinemaTheme.celluloidSurface
                                  : CinemaTheme.safelightRed.opacity(0.30 + 0.70 * intensity))
                            .frame(height: 22)
                        Text(String(format: "%02d", hour))
                            .font(CinemaTheme.eyebrow(8, weight: .regular))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                }
            }
        }
    }

    private var sevenDayChartSection: some View {
        let stats = RuleEngine.dailyDefenseTrend(days: 7, in: store.state, at: now)
        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("TREND", title: "近 7 日防禦與破防趨勢")

            Chart {
                ForEach(stats) { item in
                    BarMark(
                        x: .value("日期", item.label),
                        y: .value("擊退", item.blockedCount)
                    )
                    .foregroundStyle(CinemaTheme.kodakGold)
                    .cornerRadius(3)

                    BarMark(
                        x: .value("日期", item.label),
                        y: .value("緊急通行", item.emergencyCount)
                    )
                    .foregroundStyle(CinemaTheme.patinaGreen)
                    .cornerRadius(3)
                }
            }
            .frame(height: 165)

            HStack(spacing: 16) {
                Label("成功擊退衝動", systemImage: "square.fill")
                    .font(CinemaTheme.body(11))
                    .foregroundStyle(CinemaTheme.kodakGold)
                Label("無聲緊急通行", systemImage: "square.fill")
                    .font(CinemaTheme.body(11))
                    .foregroundStyle(CinemaTheme.patinaGreen)
            }
        }
    }

    // MARK: - Logs

    private var recentFocusReelsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader("REELS", title: "近期殺青專注鏡頭")

            if store.state.completedFocusReels.isEmpty {
                Text("尚未完成任何開拍場次。前往「片場」按下快門拍攝第一段鏡頭吧。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                ForEach(store.state.completedFocusReels.prefix(12)) { reel in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(reel.title)
                                .font(CinemaTheme.editorialSerif(15, weight: .bold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text("\(reel.durationMinutes) 分鐘 · \(reel.completedNormally ? "完整殺青" : "提前喊卡")")
                                .font(CinemaTheme.body(11))
                                .foregroundStyle(reel.completedNormally ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        Text(reel.startedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(CinemaTheme.numeric(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                    .padding(.vertical, 6)
                    EditorialRule()
                }
            }
        }
    }

    private var honestyLedgerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader("LEDGER", title: "緊急通行誠實帳本", trailing: "自我審計紀錄")

            if store.state.emergencyLogs.isEmpty {
                Text("目前尚無緊急通行紀錄，紀律表現極佳。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                ForEach(store.state.emergencyLogs.prefix(20)) { log in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(log.appName)
                                .font(CinemaTheme.body(14, weight: .semibold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            if log.fromActiveBreach {
                                Text("攔截轉入")
                                    .font(CinemaTheme.body(10, weight: .semibold))
                                    .foregroundStyle(CinemaTheme.safelightRed)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(CinemaTheme.safelightRed.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            if log.isInstantShortPass {
                                Text("極速")
                                    .font(CinemaTheme.body(10, weight: .semibold))
                                    .foregroundStyle(CinemaTheme.patinaGreen)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(CinemaTheme.patinaGreen.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            if log.wasOverQuota {
                                Text("超額")
                                    .font(CinemaTheme.body(10, weight: .semibold))
                                    .foregroundStyle(CinemaTheme.kodakGold)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(CinemaTheme.kodakGold.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            Spacer()
                            Text(log.timestamp.formatted(date: .abbreviated, time: .shortened))
                                .font(CinemaTheme.numeric(11))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Text("理由：\(log.reason)（放行 \(log.durationMinutes) 分鐘 / 等待 \(log.cooldownWaitedSeconds) 秒）")
                            .font(CinemaTheme.body(12))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                    .padding(.vertical, 6)
                    EditorialRule()
                }
            }
        }
    }

    private var recentBreachesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader("LOG", title: "近期警報攔截紀錄")

            if store.state.breachHistory.isEmpty {
                Text("尚未觸發任何警報攔截。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                ForEach(store.state.breachHistory.prefix(15)) { event in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(event.appName) · \(event.outcome.displayName)")
                                .font(CinemaTheme.body(14, weight: .semibold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text("\(event.ruleTitle) · 曝光 \(event.exposureSeconds)s")
                                .font(CinemaTheme.body(11))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        Text(event.triggeredAt.formatted(date: .omitted, time: .shortened))
                            .font(CinemaTheme.numeric(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                    .padding(.vertical, 6)
                    EditorialRule()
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
                                .font(CinemaTheme.body(15, weight: .semibold))
                                .foregroundStyle(daysLeft <= 2 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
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
                        Label("iOS 捷徑自動化設定與狀態檢查", systemImage: "bolt.shield")
                    }

                    Button {
                        showPasscodeSetup = true
                    } label: {
                        Label(
                            store.state.settingsLockEnabled ? "管理設定保護密碼（已啟用）" : "設定防手滑保護密碼（PIN）",
                            systemImage: store.state.settingsLockEnabled ? "lock.fill" : "lock.open"
                        )
                    }

                    Toggle("L2+ 顯示片場娛樂頭條速報", isOn: Binding(
                        get: { store.state.alarmSettings.showTabloidHeadlines },
                        set: { val in
                            var s = store.state.alarmSettings
                            s.showTabloidHeadlines = val
                            store.updateAlarmSettings(s)
                        }
                    ))
                    .tint(CinemaTheme.kodakGold)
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
