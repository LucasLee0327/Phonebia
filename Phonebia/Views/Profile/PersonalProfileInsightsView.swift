import Charts
import SwiftUI

public struct PersonalProfileInsightsView: View {
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var showSettingsSheet = false
    @State private var now = Date()

    @State private var showRecentReels = false
    @State private var showHonestyLedger = false
    @State private var showRecentBreaches = false
    @State private var addedHotspotIDs: Set<String> = []

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    directorProfileCard
                    EditorialRule()
                    honestSummaryKPIs
                    EditorialRule()
                    triggerFingerprintSection
                    EditorialRule()
                    impulseFunnelSection
                    EditorialRule()
                    adaptiveLearningSection
                    EditorialRule()
                    focusChronotypeAndAssetsSection
                    EditorialRule()
                    sevenDayChartSection
                    EditorialRule()
                    collapsibleRecordsSection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .cinemaScrollEdgeSafe()
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("個人與洞察")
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
            .onAppear {
                now = Date()
            }
        }
    }

    // MARK: - 1. Director Profile & 4000-Week Meter

    private var directorProfileCard: some View {
        let yearSummary = BehaviorAnalyticsEngine.buildYearInReview(in: store.state, at: now)
        let streak = RuleEngine.currentStreakDays(in: store.state, at: now)
        let discovered = store.state.cinemaArchive.discoveredArtworks.count
        let totalArt = RemotePosterAtlasService.shared.mergedCatalogEntries.count

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "DIRECTOR PROFILE",
                title: yearSummary.directorTitle,
                trailing: "\(streak) 天連勝"
            )

            if let birthYear = store.state.cinemaProfile.userBirthYear {
                let lived = FilmStripCalculator.livedWeeks(birthYear: birthYear, now: now)
                let total = FilmStripCalculator.totalLifeWeeks
                let pct = min(1.0, max(0.0, Double(lived) / Double(total)))

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("人生 4000 週膠捲進度")
                            .font(CinemaTheme.body(12))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        Spacer()
                        Text("\(lived) / \(total) 週（剩餘 \(max(0, total - lived)) 週）")
                            .font(CinemaTheme.numeric(12, weight: .semibold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(CinemaTheme.celluloidSurface)
                                .frame(height: 6)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(CinemaTheme.kodakGold)
                                .frame(width: max(6, geo.size.width * pct), height: 6)
                        }
                    }
                    .frame(height: 6)
                }
            } else {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    showSettingsSheet = true
                } label: {
                    HStack {
                        Image(systemName: "film")
                            .foregroundStyle(CinemaTheme.kodakGold)
                        Text("設定出生年份，開啟 4000 週膠捲人生進度 →")
                            .font(CinemaTheme.body(13, weight: .medium))
                            .foregroundStyle(CinemaTheme.ivoryInk)
                        Spacer()
                    }
                    .padding(12)
                    .background(CinemaTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    router.selectedTab = .archive
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("海報圖鑑收藏")
                            .font(CinemaTheme.body(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        Text("\(discovered) / \(totalArt) 款")
                            .font(CinemaTheme.numeric(15, weight: .bold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(CinemaTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))
                }
                .buttonStyle(.plain)

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    router.presentYearInReview = true
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(String(yearSummary.year)) 年度影展")
                            .font(CinemaTheme.body(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        Text("回顧 & IG 分享卡 ›")
                            .font(CinemaTheme.body(14, weight: .semibold))
                            .foregroundStyle(CinemaTheme.ivoryInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(CinemaTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(CinemaTheme.kodakGold.opacity(0.35), lineWidth: 0.6))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 2. Honest Summary KPIs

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

    // MARK: - 3. Trigger Fingerprint + One-Tap Schedule Suggestion

    private var triggerFingerprintSection: some View {
        let buckets = RuleEngine.hourlyBreachHistogram(in: store.state)
        let peak = max(1, buckets.max() ?? 1)
        let hotspots = BehaviorAnalyticsEngine.computeTriggerHotspots(in: store.state)

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("TRIGGER FINGERPRINT", title: "24 小時誘惑指紋與排程建議")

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

            if !hotspots.isEmpty {
                ForEach(hotspots) { hotspot in
                    let isAdded = addedHotspotIDs.contains(hotspot.id) || hotspot.hasCoveringSchedule
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("高危熱點 \(hotspot.formattedWindow) · \(hotspot.topAppName)")
                                .font(CinemaTheme.body(13, weight: .semibold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text("累計觸發 \(hotspot.breachCount) 次，建議納入主動防線時段。")
                                .font(CinemaTheme.body(11))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        if isAdded {
                            Text("已防護")
                                .font(CinemaTheme.body(11, weight: .semibold))
                                .foregroundStyle(CinemaTheme.patinaGreen)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(CinemaTheme.patinaGreen.opacity(0.15))
                                .clipShape(Capsule())
                        } else {
                            Button("一鍵加排程") {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                let rule = ScheduleRule(
                                    title: hotspot.suggestedRuleTitle,
                                    startMinute: hotspot.startHour * 60,
                                    endMinute: (hotspot.endHour % 24) * 60,
                                    weekdays: Weekday.allDays,
                                    appliesToAllApps: true,
                                    isEnabled: true
                                )
                                store.addSchedule(rule)
                                addedHotspotIDs.insert(hotspot.id)
                            }
                            .font(CinemaTheme.body(12, weight: .semibold))
                            .foregroundStyle(CinemaTheme.cinemaObsidian)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(CinemaTheme.kodakGold)
                            .clipShape(Capsule())
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                    .background(CinemaTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))
                }
            }
        }
    }

    // MARK: - 4. Impulse Survival Funnel

    private var impulseFunnelSection: some View {
        let funnel = BehaviorAnalyticsEngine.computeImpulseFunnel(in: store.state, at: now)
        let brakePct = Int(round(funnel.selfBrakeRate * 100))

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "IMPULSE FUNNEL",
                title: "衝動存活漏斗（自我煞車力）",
                trailing: "\(brakePct)% 煞車率"
            )

            if funnel.totalTriggers == 0 {
                Text("尚無攔截樣本。當受控 App 觸發防線時，系統會追蹤你退回、導流讀書或放棄的比例。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                GeometryReader { geo in
                    let total = max(1, CGFloat(funnel.totalTriggers))
                    HStack(spacing: 2) {
                        if funnel.graceAborts > 0 {
                            Rectangle()
                                .fill(CinemaTheme.ivoryInk)
                                .frame(width: geo.size.width * CGFloat(funnel.graceAborts) / total)
                        }
                        if funnel.studyRedirects > 0 {
                            Rectangle()
                                .fill(CinemaTheme.patinaGreen)
                                .frame(width: geo.size.width * CGFloat(funnel.studyRedirects) / total)
                        }
                        if funnel.calmDismissals > 0 {
                            Rectangle()
                                .fill(CinemaTheme.kodakGold)
                                .frame(width: geo.size.width * CGFloat(funnel.calmDismissals) / total)
                        }
                        if funnel.emergencyPasses > 0 {
                            Rectangle()
                                .fill(CinemaTheme.safelightRed)
                                .frame(width: geo.size.width * CGFloat(funnel.emergencyPasses) / total)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .frame(height: 10)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    funnelLegend("緩衝即退回", count: funnel.graceAborts, color: CinemaTheme.ivoryInk)
                    funnelLegend("導流去讀書", count: funnel.studyRedirects, color: CinemaTheme.patinaGreen)
                    funnelLegend("冷靜後放棄", count: funnel.calmDismissals, color: CinemaTheme.kodakGold)
                    funnelLegend("轉入急事放行", count: funnel.emergencyPasses, color: CinemaTheme.safelightRed)
                }

                if let delta = funnel.weekOverWeekDeltaPercent {
                    let prefix = delta >= 0 ? "本週自我煞車率較上週提升 +\(delta)%" : "本週自我煞車率較上週波動 \(delta)%"
                    Text(prefix)
                        .font(CinemaTheme.body(12, weight: .medium))
                        .foregroundStyle(delta >= 0 ? CinemaTheme.patinaGreen : CinemaTheme.kodakGold)
                }
            }
        }
    }

    private func funnelLegend(_ title: String, count: Int, color: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(title)
                .font(CinemaTheme.body(12))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Spacer()
            Text("\(count)")
                .font(CinemaTheme.numeric(12, weight: .semibold))
                .foregroundStyle(CinemaTheme.ivoryInk)
        }
    }

    // MARK: - 5. Offline Adaptive Escalation Engine

    private var adaptiveLearningSection: some View {
        let stats = AdaptiveInterventionEngine.categoryStats(from: store.state.breachHistory)
        let riskHours = AdaptiveInterventionEngine.highRiskHours(from: store.state.breachHistory).filter(\.isAdaptiveHighRisk)

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("ADAPTIVE ESCALATION", title: "會學習的介入階梯（100% 離線）")

            Toggle("自動淘汰麻木刺激，優先抽選高清醒效力語錄與預警", isOn: Binding(
                get: { store.state.alarmSettings.adaptiveLearningEnabled },
                set: { val in
                    var copy = store.state.alarmSettings
                    copy.adaptiveLearningEnabled = val
                    store.updateAlarmSettings(copy)
                }
            ))
            .font(CinemaTheme.body(13))
            .foregroundStyle(CinemaTheme.ivoryInk)
            .tint(CinemaTheme.kodakGold)

            VStack(spacing: 8) {
                ForEach(stats) { item in
                    let pct = Int(round(item.effectivenessScore * 100))
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.category.displayName)
                                .font(CinemaTheme.body(13, weight: .semibold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text("· \(item.statusLabel)")
                                .font(CinemaTheme.body(11))
                                .foregroundStyle(pct >= 70 ? CinemaTheme.patinaGreen : CinemaTheme.silverHalideSecondary)
                            Spacer()
                            Text(item.trials == 0 ? "待測試" : "\(pct)% (\(item.trials)次)")
                                .font(CinemaTheme.numeric(11, weight: .semibold))
                                .foregroundStyle(CinemaTheme.kodakGold)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(CinemaTheme.celluloidSurface)
                                    .frame(height: 4)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(pct >= 70 ? CinemaTheme.patinaGreen : (pct >= 50 ? CinemaTheme.kodakGold : CinemaTheme.safelightRed))
                                    .frame(width: max(6, geo.size.width * item.effectivenessScore), height: 4)
                            }
                        }
                        .frame(height: 4)
                    }
                }
            }

            if !riskHours.isEmpty {
                let hoursText = riskHours.map { String(format: "%02d:00", $0.hour) }.joined(separator: "、")
                Text("系統已偵測高回彈時段（\(hoursText)），若開啟自動學習將預先強化 +1 階防禦。")
                    .font(CinemaTheme.body(11))
                    .foregroundStyle(CinemaTheme.kodakGold)
            }
        }
    }

    // MARK: - 6. Focus Chronotype, Honesty Drift & Learning Dividend

    private var focusChronotypeAndAssetsSection: some View {
        let drift = BehaviorAnalyticsEngine.computeHonestyDrift(in: store.state)
        let chrono = BehaviorAnalyticsEngine.computeFocusChronotype(in: store.state)
        let dividend = BehaviorAnalyticsEngine.computeLearningDividend(in: store.state)

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("BEHAVIOR ASSETS", title: "誠實對帳・專注節律・轉化資產")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                insightBox(
                    eyebrow: "HONESTY DRIFT",
                    title: "宣稱 vs 實際停留",
                    value: drift.trackedSessionCount == 0
                        ? "尚無已追蹤樣本"
                        : "宣稱 \(drift.declaredMinutes)m → 實待 \(drift.actualMinutes)m",
                    detail: drift.overstayMinutes > 0
                        ? "多滑了 \(drift.overstayMinutes) 分鐘"
                        : String(format: "已累計奪回 %.1f 小時白晝", drift.reclaimedFocusHours)
                )

                insightBox(
                    eyebrow: "CHRONOTYPE",
                    title: "深度專注黃金節律",
                    value: chrono.bestTimeBandLabel,
                    detail: chrono.totalReels > 0
                        ? "殺青率 \(Int(round(chrono.completionRate * 100)))% · \(chrono.bestDurationBracketLabel)"
                        : "開拍滿 1 場即可開始分析"
                )

                insightBox(
                    eyebrow: "STUDY REDIRECT",
                    title: "衝動轉化學習資產",
                    value: "\(dividend.studyRedirectCount) 次改去讀書",
                    detail: "累計雙倍充能 \(dividend.doubleBonusCredits) 次（估計專注 \(dividend.estimatedStudyMinutes)m）"
                )

                insightBox(
                    eyebrow: "SM-2 MEMORY",
                    title: "閃卡代價複習累積",
                    value: "\(dividend.totalFlashcardReviews) 次複習",
                    detail: "已熟記卡片 \(dividend.flashcardsMasteredCount) 張"
                )
            }
        }
    }

    private func insightBox(eyebrow: String, title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(CinemaTheme.eyebrow(9, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .tracking(1.2)
            Text(title)
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Text(value)
                .font(CinemaTheme.body(14, weight: .semibold))
                .foregroundStyle(CinemaTheme.ivoryInk)
                .lineLimit(2)
            Text(detail)
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))
    }

    // MARK: - 7. 7-Day Trend Chart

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

    // MARK: - 8. Collapsible Logs

    private var collapsibleRecordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("LOGS", title: "片場明細紀錄")

            DisclosureGroup("近期殺青專注鏡頭（\(store.state.completedFocusReels.count)）", isExpanded: $showRecentReels) {
                if store.state.completedFocusReels.isEmpty {
                    Text("尚未完成任何開拍場次。")
                        .font(CinemaTheme.body(12))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .padding(.top, 6)
                } else {
                    VStack(spacing: 0) {
                        ForEach(store.state.completedFocusReels.prefix(12)) { reel in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(reel.title)
                                        .font(CinemaTheme.editorialSerif(14, weight: .bold))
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
                    .padding(.top, 6)
                }
            }
            .font(CinemaTheme.body(14, weight: .semibold))
            .foregroundStyle(CinemaTheme.ivoryInk)
            .tint(CinemaTheme.kodakGold)

            EditorialRule()

            DisclosureGroup("緊急通行誠實帳本（\(store.state.emergencyLogs.count)）", isExpanded: $showHonestyLedger) {
                if store.state.emergencyLogs.isEmpty {
                    Text("目前尚無緊急通行紀錄，紀律表現極佳。")
                        .font(CinemaTheme.body(12))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .padding(.top, 6)
                } else {
                    VStack(spacing: 0) {
                        ForEach(store.state.emergencyLogs.prefix(20)) { log in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(log.appName)
                                        .font(CinemaTheme.body(14, weight: .semibold))
                                        .foregroundStyle(CinemaTheme.ivoryInk)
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
                    .padding(.top, 6)
                }
            }
            .font(CinemaTheme.body(14, weight: .semibold))
            .foregroundStyle(CinemaTheme.ivoryInk)
            .tint(CinemaTheme.kodakGold)

            EditorialRule()

            DisclosureGroup("近期警報攔截紀錄（\(store.state.breachHistory.count)）", isExpanded: $showRecentBreaches) {
                if store.state.breachHistory.isEmpty {
                    Text("尚未觸發任何警報攔截。")
                        .font(CinemaTheme.body(12))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .padding(.top, 6)
                } else {
                    VStack(spacing: 0) {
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
                    .padding(.top, 6)
                }
            }
            .font(CinemaTheme.body(14, weight: .semibold))
            .foregroundStyle(CinemaTheme.ivoryInk)
            .tint(CinemaTheme.kodakGold)
        }
    }
}
