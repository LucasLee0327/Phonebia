import Foundation

public enum PosterEngine {
    private static let stickers: [(title: String, symbol: String)] = [
        ("金馬場記板", "clapperboard.fill"),
        ("一鏡到底", "film.fill"),
        ("柯達金格", "camera.aperture"),
        ("暗房微光", "sparkles"),
        ("黃金焦段", "scope"),
        ("剪輯師的偏愛", "scissors")
    ]

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    public static func evaluateUnlockedStyles(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Set<PosterGenreStyle> {
        var unlocked: Set<PosterGenreStyle> = [.kodakWarmDoc, .nordicMinimal]
        for raw in state.cinemaArchive.unlockedStyles {
            if let style = PosterGenreStyle(rawValue: raw) {
                unlocked.insert(style)
            }
        }

        // 1) 凌晨守夜人: 00:00–03:00 零破戒解鎖 (after 03:00 on that day)
        let hour = calendar.component(.hour, from: date)
        if !state.monitoredApps.isEmpty && hour >= 3 {
            let hadMidnightBreach = state.breachHistory.contains { event in
                guard calendar.isDate(event.triggeredAt, inSameDayAs: date) else { return false }
                let h = calendar.component(.hour, from: event.triggeredAt)
                return h < 3
            }
            if !hadMidnightBreach {
                unlocked.insert(.midnightNeon)
            }
        }

        // 2) IMAX 燙金特展版: 連續 7 天無未贖回 NG
        let hasUnredeemedNG = state.isTonightPosterSeizedNG || state.cinemaArchive.posters.contains { $0.isSeizedNG }
        if RuleEngine.currentStreakDays(in: state, at: date, calendar: calendar) >= 7 && !hasUnredeemedNG {
            unlocked.insert(.imaxGold)
        }

        // 3) 法式新浪潮黑白: 衝動導流學習 App 達 5 次
        let redirectCount = state.breachHistory.filter { $0.outcome == .redirectedToStudy }.count
        if redirectCount >= 5 {
            unlocked.insert(.frenchNewWave)
        }

        // 4) 復古太空歌劇: 累計專注滿 10 小時 (600 分鐘)
        let totalFocusMinutes = state.completedFocusReels.reduce(0) { $0 + $1.durationMinutes }
        if totalFocusMinutes >= 600 {
            unlocked.insert(.retroSpaceOpera)
        }

        return unlocked
    }

    public static func canClaimDailies(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        let hour = calendar.component(.hour, from: date)
        guard hour >= 12 else { return false }

        let key = dayKey(for: date, calendar: calendar)
        if state.cinemaArchive.dailiesCards.contains(where: { $0.dayKey == key }) {
            return false
        }

        let focusSessions = RuleEngine.todayFocusSessionCount(in: state, at: date, calendar: calendar)
        let blockedCount = RuleEngine.todayBlockedCount(in: state, at: date, calendar: calendar)
        let hasDoubleBonusToday = state.dailyDoubleBonusCount > 0
            && state.dailyDoubleBonusDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false

        return focusSessions >= 1 || blockedCount >= 1 || hasDoubleBonusToday
    }

    public static func generateDailiesCard(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> DailiesCard {
        let key = dayKey(for: date, calendar: calendar)
        let focusMinutes = RuleEngine.todayFocusMinutes(in: state, at: date, calendar: calendar)
        let focusSessions = RuleEngine.todayFocusSessionCount(in: state, at: date, calendar: calendar)
        let blockedCount = RuleEngine.todayBlockedCount(in: state, at: date, calendar: calendar)
        let seed = abs(key.hashValue) + focusSessions + blockedCount
        let sticker = stickers[seed % stickers.count]

        let note: String
        if focusMinutes >= 45 {
            note = "上午膠捲曝光紮實，今晚適合在暗房沖洗一張高對比精品海報。"
        } else if blockedCount >= 2 {
            note = "成功守住 \(blockedCount) 次大拇指突襲，膠捲齒孔完好無傷。"
        } else {
            note = "今日場記板已拍響，繼續把時間留給真正重要的鏡頭。"
        }

        return DailiesCard(
            dayKey: key,
            createdAt: date,
            focusMinutes: focusMinutes,
            focusSessions: focusSessions,
            blockedCount: blockedCount,
            stickerTitle: sticker.title,
            stickerSymbol: sticker.symbol,
            note: note
        )
    }

    public static func generateTitleAndSubtitle(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> (title: String, subtitle: String) {
        let todayReels = state.completedFocusReels
            .filter { calendar.isDate($0.startedAt, inSameDayAs: date) }
            .sorted { $0.durationMinutes > $1.durationMinutes }

        let blocked = RuleEngine.todayBlockedCount(in: state, at: date, calendar: calendar)
        let focusMinutes = RuleEngine.todayFocusMinutes(in: state, at: date, calendar: calendar)

        if let topReel = todayReels.first,
           !topReel.title.isEmpty,
           !topReel.title.hasPrefix("無題場次") {
            return (
                "《\(topReel.title)的勝利》",
                "今日累積 \(focusMinutes) 分鐘深度片場時間，擊退 \(blocked) 次演算法誘惑。"
            )
        }

        let lateNightClean = calendar.component(.hour, from: date) >= 3 && !state.breachHistory.contains {
            calendar.isDate($0.triggeredAt, inSameDayAs: date) && calendar.component(.hour, from: $0.triggeredAt) < 3
        }
        if blocked >= 5 {
            return (
                "《大拇指叛變記》",
                "面對 \(blocked) 次誘惑仍成功奪回主控權的硬派剪輯日。"
            )
        }
        if lateNightClean && focusMinutes > 0 {
            return (
                "《凌晨兩點的清醒者》",
                "在城市最安靜的 35mm 底片上，留下 \(focusMinutes) 分鐘純粹星光。"
            )
        }
        return (
            "《35mm 的安靜白晝》",
            "把大拇指的衝動留在暗房門外，今天依然是自己人生的導演。"
        )
    }

    public static func generateNightlyPoster(
        in state: PhonebiaState,
        preferredTemplate: PosterLayoutTemplate? = nil,
        preferredStyle: PosterGenreStyle? = nil,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> CinemaPoster {
        let key = dayKey(for: date, calendar: calendar)
        let unlocked = evaluateUnlockedStyles(in: state, at: date, calendar: calendar)

        let chosenStyle: PosterGenreStyle
        if let preferredStyle, unlocked.contains(preferredStyle) {
            chosenStyle = preferredStyle
        } else {
            let specialStyles = unlocked.filter { !$0.isDefaultUnlocked }.sorted { $0.rawValue < $1.rawValue }
            if let special = specialStyles.first {
                chosenStyle = special
            } else {
                let ordered = PosterGenreStyle.allCases.filter { unlocked.contains($0) }
                let idx = abs(key.hashValue) % max(1, ordered.count)
                chosenStyle = ordered[idx]
            }
        }

        let lastTemplate = state.cinemaArchive.posters.first?.layoutTemplate
        let chosenTemplate: PosterLayoutTemplate
        if let preferredTemplate {
            chosenTemplate = preferredTemplate
        } else {
            let candidates = PosterLayoutTemplate.allCases.filter { $0 != lastTemplate }
            let idx = (abs(key.hashValue) + state.cinemaArchive.posters.count) % max(1, candidates.count)
            chosenTemplate = candidates[idx]
        }

        let focusMinutes = RuleEngine.todayFocusMinutes(in: state, at: date, calendar: calendar)
        let blocked = RuleEngine.todayBlockedCount(in: state, at: date, calendar: calendar)
        let soberPercent = Int(round(RuleEngine.todaySoberRatio(in: state, at: date, calendar: calendar) * 100))
        let copy = generateTitleAndSubtitle(in: state, at: date, calendar: calendar)
        let credit = "導演：你｜擊退誘惑 \(blocked) 次｜有效鏡頭 \(focusMinutes) 分鐘"

        return CinemaPoster(
            dayKey: key,
            createdAt: date,
            title: copy.title,
            subtitle: copy.subtitle,
            directorCredit: credit,
            layoutTemplate: chosenTemplate,
            genreStyle: chosenStyle,
            focusMinutes: focusMinutes,
            blockedCount: blocked,
            soberPercent: soberPercent,
            isSeizedNG: state.isTonightPosterSeizedNG,
            redeemedAt: nil
        )
    }
}
