import Foundation

public struct PosterArtworkEntry: Identifiable, Hashable, Sendable {
    public let catalogNumber: Int
    public let assetName: String
    public let genres: [PosterGenreStyle]
    public let minRarity: PosterRarity
    public let moodTitle: String
    public let dropArchetype: PosterDropArchetype
    public let conditionHint: String

    public var id: String { assetName }

    public init(
        catalogNumber: Int = 1,
        assetName: String,
        genres: [PosterGenreStyle],
        minRarity: PosterRarity = .standard,
        moodTitle: String,
        dropArchetype: PosterDropArchetype = .dailyStandard,
        conditionHint: String = "完成當日基礎片場記錄"
    ) {
        self.catalogNumber = catalogNumber
        self.assetName = assetName
        self.genres = genres
        self.minRarity = minRarity
        self.moodTitle = moodTitle
        self.dropArchetype = dropArchetype
        self.conditionHint = conditionHint
    }
}

public struct PosterPerformanceSnapshot: Hashable, Sendable {
    public let focusMinutes: Int
    public let focusSessions: Int
    public let blockedCount: Int
    public let studyRedirectCount: Int
    public let emergencyCount: Int
    public let soberPercent: Int
    public let streakDays: Int
    public let isSeizedNG: Bool
    public let matchedArchetypes: Set<PosterDropArchetype>
}

public enum PosterArtworkCatalog {
    /// 15-artwork Nano Banana key visual atlas (6 starter + 9 performance drops across all 4 rarities).
    public static let allEntries: [PosterArtworkEntry] = [
        // 01–05: 35mm 典藏 (.standard)
        PosterArtworkEntry(
            catalogNumber: 1,
            assetName: "poster_art_kodak_study",
            genres: [.kodakWarmDoc],
            minRarity: .standard,
            moodTitle: "暖金書頁與片盒",
            dropArchetype: .dailyStandard,
            conditionHint: "完成當日任一場開拍或防禦記錄"
        ),
        PosterArtworkEntry(
            catalogNumber: 2,
            assetName: "poster_art_nordic_fog",
            genres: [.nordicMinimal],
            minRarity: .standard,
            moodTitle: "霧海木橋與極簡靜默",
            dropArchetype: .calmEvening,
            conditionHint: "當日零超額緊急通行且有專注記錄"
        ),
        PosterArtworkEntry(
            catalogNumber: 3,
            assetName: "poster_art_morning_espresso",
            genres: [.kodakWarmDoc],
            minRarity: .standard,
            moodTitle: "晨光百葉與濃縮咖啡",
            dropArchetype: .morningPremiere,
            conditionHint: "上午 12:00 前完成至少 1 場開拍"
        ),
        PosterArtworkEntry(
            catalogNumber: 4,
            assetName: "poster_art_rainy_tram",
            genres: [.nordicMinimal],
            minRarity: .standard,
            moodTitle: "微雨電車與暮色長街",
            dropArchetype: .impulseBreaker,
            conditionHint: "單日成功擊退誘惑達 3 次以上"
        ),
        PosterArtworkEntry(
            catalogNumber: 5,
            assetName: "poster_art_library_lamp",
            genres: [.kodakWarmDoc, .frenchNewWave],
            minRarity: .standard,
            moodTitle: "深夜檯燈與空白筆記",
            dropArchetype: .studyRedirect,
            conditionHint: "透過「改去讀書」成功導流學習 App"
        ),

        // 06–09: 銀鹽手洗 (.silverPrint)
        PosterArtworkEntry(
            catalogNumber: 6,
            assetName: "poster_art_empty_cinema",
            genres: [.frenchNewWave],
            minRarity: .silverPrint,
            moodTitle: "無人影廳與放映光束",
            dropArchetype: .zeroBreachDay,
            conditionHint: "銀鹽手洗｜整日零破戒且專注 ≥ 45m"
        ),
        PosterArtworkEntry(
            catalogNumber: 7,
            assetName: "poster_art_midnight_window",
            genres: [.midnightNeon],
            minRarity: .silverPrint,
            moodTitle: "凌晨兩點雨窗微光",
            dropArchetype: .midnightWatch,
            conditionHint: "銀鹽手洗｜00:00–03:00 零破戒＋專注 ≥ 45m"
        ),
        PosterArtworkEntry(
            catalogNumber: 8,
            assetName: "poster_art_nouvelle_vague",
            genres: [.frenchNewWave],
            minRarity: .silverPrint,
            moodTitle: "銀鹽濕石巷弄長影",
            dropArchetype: .studyRedirect,
            conditionHint: "銀鹽手洗｜導流學習＋專注 ≥ 45m"
        ),
        PosterArtworkEntry(
            catalogNumber: 9,
            assetName: "poster_art_harbor_dawn",
            genres: [.nordicMinimal],
            minRarity: .silverPrint,
            moodTitle: "拂曉霧港與孤燈塔",
            dropArchetype: .morningPremiere,
            conditionHint: "銀鹽手洗｜晨間開拍＋專注 ≥ 45m"
        ),

        // 10–12: 影展競賽 (.festivalSelect)
        PosterArtworkEntry(
            catalogNumber: 10,
            assetName: "poster_art_jazz_vinyl",
            genres: [.kodakWarmDoc],
            minRarity: .festivalSelect,
            moodTitle: "黑膠唱盤與暗房琥珀",
            dropArchetype: .marathonReel,
            conditionHint: "影展競賽｜專注 ≥ 90m 且清醒 ≥ 92%"
        ),
        PosterArtworkEntry(
            catalogNumber: 11,
            assetName: "poster_art_neon_overpass",
            genres: [.midnightNeon],
            minRarity: .festivalSelect,
            moodTitle: "夜雨天橋青紅光影",
            dropArchetype: .comebackWin,
            conditionHint: "影展競賽｜曾遇 L2+ 誘惑仍逆轉擊退且專注 ≥ 90m"
        ),
        PosterArtworkEntry(
            catalogNumber: 12,
            assetName: "poster_art_monochrome_stairs",
            genres: [.frenchNewWave],
            minRarity: .festivalSelect,
            moodTitle: "新浪潮幾何石階",
            dropArchetype: .scholarRedemption,
            conditionHint: "影展競賽｜導流學習或閃卡贖回＋專注 ≥ 90m"
        ),

        // 13–15: 金棕櫚特映 (.palmeOr)
        PosterArtworkEntry(
            catalogNumber: 13,
            assetName: "poster_art_palme_gold",
            genres: [.imaxGold, .kodakWarmDoc],
            minRarity: .palmeOr,
            moodTitle: "放映室金束特映",
            dropArchetype: .palmeStreak,
            conditionHint: "金棕櫚特映｜連續 7 天守戒無未贖回 NG"
        ),
        PosterArtworkEntry(
            catalogNumber: 14,
            assetName: "poster_art_space_opera",
            genres: [.retroSpaceOpera],
            minRarity: .palmeOr,
            moodTitle: "70mm 琥珀日蝕穹頂",
            dropArchetype: .palmeMarathon,
            conditionHint: "金棕櫚特映｜單日深度專注 ≥ 150m"
        ),
        PosterArtworkEntry(
            catalogNumber: 15,
            assetName: "poster_art_alpine_observatory",
            genres: [.retroSpaceOpera, .imaxGold],
            minRarity: .palmeOr,
            moodTitle: "雪嶺天文台星軌",
            dropArchetype: .palmeFlawless,
            conditionHint: "金棕櫚特映｜專注 ≥ 150m 且 100% 清醒零急事"
        )
    ]

    public static var allAssetNames: [String] {
        allEntries.map(\.assetName)
    }

    public static func selectAssetName(
        for genre: PosterGenreStyle,
        rarity: PosterRarity,
        dayKey: String
    ) -> String {
        selectAssetName(
            for: genre,
            rarity: rarity,
            matchedArchetypes: [],
            discoveredAssets: [],
            dayKey: dayKey
        )
    }

    public static func selectAssetName(
        for genre: PosterGenreStyle,
        rarity: PosterRarity,
        matchedArchetypes: Set<PosterDropArchetype>,
        discoveredAssets: Set<String>,
        dayKey: String
    ) -> String {
        let rarityEligible = allEntries.filter { $0.minRarity.tierRank <= rarity.tierRank }
        let basePool = rarityEligible.isEmpty ? allEntries : rarityEligible

        let exactRarityAndArchetype = basePool.filter {
            $0.minRarity == rarity && matchedArchetypes.contains($0.dropArchetype)
        }
        let archetypePool = basePool.filter { matchedArchetypes.contains($0.dropArchetype) }
        let genrePool = basePool.filter { $0.genres.contains(genre) }

        let candidatePool: [PosterArtworkEntry]
        if !exactRarityAndArchetype.isEmpty {
            candidatePool = exactRarityAndArchetype
        } else if !archetypePool.isEmpty {
            candidatePool = archetypePool
        } else if !genrePool.isEmpty {
            candidatePool = genrePool
        } else {
            candidatePool = basePool
        }

        let undiscovered = candidatePool.filter { !discoveredAssets.contains($0.assetName) }
        let pool = undiscovered.isEmpty ? candidatePool : undiscovered

        var hash = 5381
        for scalar in (dayKey + ":" + genre.rawValue + ":" + rarity.rawValue).unicodeScalars {
            hash = ((hash << 5) &+ hash) &+ Int(scalar.value)
        }
        let idx = abs(hash) % max(1, pool.count)
        return pool[idx].assetName
    }
}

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

    public static func evaluatePerformanceSnapshot(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> PosterPerformanceSnapshot {
        let todayReels = state.completedFocusReels.filter { calendar.isDate($0.startedAt, inSameDayAs: date) }
        let focusMinutes = todayReels.reduce(0) { $0 + $1.durationMinutes }
        let focusSessions = todayReels.count

        let todayBreaches = state.breachHistory.filter {
            calendar.isDate($0.triggeredAt, inSameDayAs: date) && $0.outcome != .bypassedForCall
        }
        let blockedCount = todayBreaches.filter { $0.outcome.countsAsBlocked }.count
        let studyRedirectCount = todayBreaches.filter { $0.outcome == .redirectedToStudy }.count
        let emergencyCount = todayBreaches.filter { $0.outcome == .escalatedToEmergency }.count
        let soberPercent = Int(round(RuleEngine.todaySoberRatio(in: state, at: date, calendar: calendar) * 100))
        let streakDays = RuleEngine.currentStreakDays(in: state, at: date, calendar: calendar)

        var matched: Set<PosterDropArchetype> = [.dailyStandard]
        if todayReels.contains(where: { calendar.component(.hour, from: $0.startedAt) < 12 }) {
            matched.insert(.morningPremiere)
        }
        if emergencyCount == 0 && focusMinutes > 0 {
            matched.insert(.calmEvening)
        }
        if studyRedirectCount >= 1 {
            matched.insert(.studyRedirect)
        }
        if blockedCount >= 3 {
            matched.insert(.impulseBreaker)
        }
        let hour = calendar.component(.hour, from: date)
        let hadMidnightBreach = todayBreaches.contains { calendar.component(.hour, from: $0.triggeredAt) < 3 }
        if !state.monitoredApps.isEmpty && hour >= 3 && !hadMidnightBreach {
            matched.insert(.midnightWatch)
        }
        if todayBreaches.isEmpty && focusSessions >= 1 {
            matched.insert(.zeroBreachDay)
        }
        if focusMinutes >= 60 {
            matched.insert(.marathonReel)
        }
        if blockedCount >= 2 && todayBreaches.contains(where: { ($0.escalationLevel ?? 0) >= 2 && $0.outcome.countsAsBlocked }) {
            matched.insert(.comebackWin)
        }
        if focusMinutes >= 90 && soberPercent >= 92 {
            matched.insert(.deepFocusMaster)
        }
        if (studyRedirectCount >= 1 || todayBreaches.contains { $0.unlockMethod == "flashcards3" }) && focusMinutes >= 90 {
            matched.insert(.scholarRedemption)
        }
        if streakDays >= 7 && !state.isTonightPosterSeizedNG {
            matched.insert(.palmeStreak)
        }
        if focusMinutes >= 150 {
            matched.insert(.palmeMarathon)
        }
        if focusMinutes >= 150 && emergencyCount == 0 && soberPercent >= 98 {
            matched.insert(.palmeFlawless)
        }

        return PosterPerformanceSnapshot(
            focusMinutes: focusMinutes,
            focusSessions: focusSessions,
            blockedCount: blockedCount,
            studyRedirectCount: studyRedirectCount,
            emergencyCount: emergencyCount,
            soberPercent: soberPercent,
            streakDays: streakDays,
            isSeizedNG: state.isTonightPosterSeizedNG,
            matchedArchetypes: matched
        )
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

        let hasUnredeemedNG = state.isTonightPosterSeizedNG || state.cinemaArchive.posters.contains { $0.isSeizedNG }
        if RuleEngine.currentStreakDays(in: state, at: date, calendar: calendar) >= 7 && !hasUnredeemedNG {
            unlocked.insert(.imaxGold)
        }

        let redirectCount = state.breachHistory.filter { $0.outcome == .redirectedToStudy }.count
        if redirectCount >= 5 {
            unlocked.insert(.frenchNewWave)
        }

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

    public static func evaluateRarity(
        focusMinutes: Int,
        blockedCount: Int,
        soberPercent: Int,
        streakDays: Int,
        isSeizedNG: Bool
    ) -> PosterRarity {
        if isSeizedNG {
            return .standard
        }
        if (focusMinutes >= 150 && soberPercent >= 95) || (streakDays >= 7 && focusMinutes >= 45 && soberPercent >= 95) {
            return .palmeOr
        }
        if focusMinutes >= 90 && soberPercent >= 92 && blockedCount >= 1 {
            return .festivalSelect
        }
        if focusMinutes >= 45 && soberPercent >= 85 {
            return .silverPrint
        }
        return .standard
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

        let perf = evaluatePerformanceSnapshot(in: state, at: date, calendar: calendar)
        let rarity = evaluateRarity(
            focusMinutes: perf.focusMinutes,
            blockedCount: perf.blockedCount,
            soberPercent: perf.soberPercent,
            streakDays: perf.streakDays,
            isSeizedNG: perf.isSeizedNG
        )
        let artworkAssetName = PosterArtworkCatalog.selectAssetName(
            for: chosenStyle,
            rarity: rarity,
            matchedArchetypes: perf.matchedArchetypes,
            discoveredAssets: state.cinemaArchive.discoveredArtworks,
            dayKey: key
        )
        let copy = generateTitleAndSubtitle(in: state, at: date, calendar: calendar)
        let credit = "導演：你｜擊退誘惑 \(perf.blockedCount) 次｜有效鏡頭 \(perf.focusMinutes) 分鐘"

        return CinemaPoster(
            dayKey: key,
            createdAt: date,
            title: copy.title,
            subtitle: copy.subtitle,
            directorCredit: credit,
            layoutTemplate: chosenTemplate,
            genreStyle: chosenStyle,
            rarity: rarity,
            artworkAssetName: artworkAssetName,
            focusMinutes: perf.focusMinutes,
            blockedCount: perf.blockedCount,
            soberPercent: perf.soberPercent,
            isSeizedNG: perf.isSeizedNG,
            redeemedAt: nil
        )
    }
}
