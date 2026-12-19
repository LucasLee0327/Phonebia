import Foundation

public struct PosterArtworkEntry: Identifiable, Hashable, Sendable {
    public let catalogNumber: Int
    public let assetName: String
    public let genres: [PosterGenreStyle]
    public let themeID: String
    public let minRarity: PosterRarity
    public let moodTitle: String
    public let dropArchetype: PosterDropArchetype
    public let conditionHint: String
    public let poeticTitleZH: String?
    public let poeticTitleEN: String?
    public let remoteURLString: String?
    public let topScrim: Double
    public let bottomScrim: Double
    public let isLightTop: Bool
    public let season: Int

    public var id: String { assetName }

    public init(
        catalogNumber: Int = 1,
        assetName: String,
        genres: [PosterGenreStyle],
        themeID: String? = nil,
        minRarity: PosterRarity = .standard,
        moodTitle: String,
        dropArchetype: PosterDropArchetype = .dailyStandard,
        conditionHint: String = "完成當日基礎片場記錄",
        poeticTitleZH: String? = nil,
        poeticTitleEN: String? = nil,
        remoteURLString: String? = nil,
        topScrim: Double = 0.42,
        bottomScrim: Double = 0.56,
        isLightTop: Bool = false,
        season: Int = 1
    ) {
        self.catalogNumber = catalogNumber
        self.assetName = assetName
        self.genres = genres
        self.themeID = themeID ?? genres.first?.themeID ?? "dawn_study"
        self.minRarity = minRarity
        self.moodTitle = moodTitle
        self.dropArchetype = dropArchetype
        self.conditionHint = conditionHint
        self.poeticTitleZH = poeticTitleZH
        self.poeticTitleEN = poeticTitleEN
        self.remoteURLString = remoteURLString
        self.topScrim = topScrim
        self.bottomScrim = bottomScrim
        self.isLightTop = isLightTop
        self.season = season
    }
}

public struct PosterPerformanceSnapshot: Hashable, Sendable {
    public let focusMinutes: Int
    public let equivalentMinutes: Int
    public let focusSessions: Int
    public let blockedCount: Int
    public let studyRedirectCount: Int
    public let doubleBonusCountToday: Int
    public let emergencyCount: Int
    public let soberPercent: Int
    public let streakDays: Int
    public let isSeizedNG: Bool
    public let redeemedComebackToday: Bool
    public let matchedArchetypes: Set<PosterDropArchetype>
}

public enum PosterArtworkCatalog {
    /// 15 bundled offline-guaranteed Nano Banana artworks (Season 1 adds 12+ via Phonebia-posters).
    public static let allEntries: [PosterArtworkEntry] = [
        // 01–05: 35mm 典藏 (.standard)
        PosterArtworkEntry(
            catalogNumber: 1,
            assetName: "poster_art_kodak_study",
            genres: [.kodakWarmDoc],
            themeID: "dawn_study",
            minRarity: .standard,
            moodTitle: "暖金書頁與片盒",
            dropArchetype: .dailyStandard,
            conditionHint: "晨光與書房｜35mm 典藏盲盒池",
            poeticTitleZH: "書頁停在光裡的那一小時",
            poeticTitleEN: "AN HOUR ON THE LIT PAGE",
            topScrim: 0.33,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 2,
            assetName: "poster_art_nordic_fog",
            genres: [.nordicMinimal],
            themeID: "nordic_silence",
            minRarity: .standard,
            moodTitle: "霧海木橋與極簡靜默",
            dropArchetype: .calmEvening,
            conditionHint: "荒原與靜海｜35mm 典藏盲盒池",
            poeticTitleZH: "霧氣散開前的孤橋",
            poeticTitleEN: "WOODEN PIER BEFORE THE MIST",
            topScrim: 0.45,
            bottomScrim: 0.48
        ),
        PosterArtworkEntry(
            catalogNumber: 3,
            assetName: "poster_art_morning_espresso",
            genres: [.kodakWarmDoc],
            themeID: "dawn_study",
            minRarity: .standard,
            moodTitle: "晨光百葉與濃縮咖啡",
            dropArchetype: .morningPremiere,
            conditionHint: "晨光與書房｜上午開拍更容易遇見",
            poeticTitleZH: "百葉窗切開的第三個清晨",
            poeticTitleEN: "THIRD MORNING THROUGH BLINDS",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 4,
            assetName: "poster_art_rainy_tram",
            genres: [.nordicMinimal],
            themeID: "nordic_silence",
            minRarity: .standard,
            moodTitle: "微雨電車與暮色長街",
            dropArchetype: .impulseBreaker,
            conditionHint: "荒原與靜海｜35mm 典藏盲盒池",
            poeticTitleZH: "雨窗外的無聲電車線",
            poeticTitleEN: "TRAMLINE IN QUIET RAIN",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 5,
            assetName: "poster_art_library_lamp",
            genres: [.kodakWarmDoc, .frenchNewWave],
            themeID: "dawn_study",
            minRarity: .standard,
            moodTitle: "斜陽書廊與浮塵",
            dropArchetype: .studyRedirect,
            conditionHint: "晨光與書房｜導流學習更容易遇見",
            poeticTitleZH: "斜陽穿過橡木書廊",
            poeticTitleEN: "SUNBEAMS ACROSS THE OAK CORRIDOR",
            topScrim: 0.33,
            bottomScrim: 0.48
        ),

        // 06–09: 銀鹽手洗 (.silverPrint)
        PosterArtworkEntry(
            catalogNumber: 6,
            assetName: "poster_art_empty_cinema",
            genres: [.frenchNewWave],
            themeID: "nouvelle_vague",
            minRarity: .silverPrint,
            moodTitle: "無人影廳與放映光束",
            dropArchetype: .zeroBreachDay,
            conditionHint: "新浪潮與劇場｜銀鹽手洗以上抽池",
            poeticTitleZH: "為自己保留的一排空席",
            poeticTitleEN: "EMPTY SEATS FOR ONE PROJECTION",
            topScrim: 0.32,
            bottomScrim: 0.47
        ),
        PosterArtworkEntry(
            catalogNumber: 7,
            assetName: "poster_art_midnight_window",
            genres: [.midnightNeon],
            themeID: "midnight_neon",
            minRarity: .silverPrint,
            moodTitle: "凌晨兩點雨窗微光",
            dropArchetype: .midnightWatch,
            conditionHint: "雨夜與霓虹｜銀鹽手洗以上抽池",
            poeticTitleZH: "雨聲替我按下了靜音",
            poeticTitleEN: "MUTED BY THE MIDNIGHT RAIN",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 8,
            assetName: "poster_art_nouvelle_vague",
            genres: [.frenchNewWave],
            themeID: "nouvelle_vague",
            minRarity: .silverPrint,
            moodTitle: "銀鹽濕石巷弄長影",
            dropArchetype: .studyRedirect,
            conditionHint: "新浪潮與劇場｜銀鹽手洗以上抽池",
            poeticTitleZH: "轉身走向書桌的背影",
            poeticTitleEN: "FOOTSTEPS PAST THE WET ALLEY",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 9,
            assetName: "poster_art_harbor_dawn",
            genres: [.nordicMinimal],
            themeID: "nordic_silence",
            minRarity: .silverPrint,
            moodTitle: "拂曉霧港與孤燈塔",
            dropArchetype: .morningPremiere,
            conditionHint: "荒原與靜海｜銀鹽手洗以上抽池",
            poeticTitleZH: "霧港燈塔校準焦距",
            poeticTitleEN: "LIGHTHOUSE CALIBRATING THE DAWN",
            topScrim: 0.45,
            bottomScrim: 0.48
        ),

        // 10–12: 影展競賽 (.festivalSelect)
        PosterArtworkEntry(
            catalogNumber: 10,
            assetName: "poster_art_jazz_vinyl",
            genres: [.kodakWarmDoc],
            themeID: "cosmic_mythos",
            minRarity: .festivalSelect,
            moodTitle: "黑膠唱盤與暗房琥珀",
            dropArchetype: .deepFocusMaster,
            conditionHint: "星際與超現實｜影展競賽抽池",
            poeticTitleZH: "針尖落下的九十分鐘",
            poeticTitleEN: "NINETY MINUTES ON THE NEEDLE",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 11,
            assetName: "poster_art_neon_overpass",
            genres: [.midnightNeon],
            themeID: "midnight_neon",
            minRarity: .festivalSelect,
            moodTitle: "夜雨天橋青紅光影",
            dropArchetype: .comebackWin,
            conditionHint: "雨夜與霓虹｜影展競賽抽池",
            poeticTitleZH: "霓虹天橋下的反方向步行",
            poeticTitleEN: "WALKING AGAINST THE NEON TIDE",
            topScrim: 0.32,
            bottomScrim: 0.47
        ),
        PosterArtworkEntry(
            catalogNumber: 12,
            assetName: "poster_art_monochrome_stairs",
            genres: [.frenchNewWave],
            themeID: "nouvelle_vague",
            minRarity: .festivalSelect,
            moodTitle: "新浪潮幾何石階",
            dropArchetype: .scholarRedemption,
            conditionHint: "新浪潮與劇場｜影展競賽抽池",
            poeticTitleZH: "拒絕被剪輯的旋轉階梯",
            poeticTitleEN: "SPIRAL STAIRS OF THE UNCUT DAY",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),

        // 13–15: 金棕櫚特映 (.palmeOr)
        PosterArtworkEntry(
            catalogNumber: 13,
            assetName: "poster_art_palme_gold",
            genres: [.imaxGold, .kodakWarmDoc],
            themeID: "cosmic_mythos",
            minRarity: .palmeOr,
            moodTitle: "放映室金束特映",
            dropArchetype: .palmeStreak,
            conditionHint: "星際與超現實｜金棕櫚特映孤本池",
            poeticTitleZH: "穿過暗室的金棕櫚光束",
            poeticTitleEN: "PALME BEAM THROUGH THE DARKROOM",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 14,
            assetName: "poster_art_space_opera",
            genres: [.retroSpaceOpera],
            themeID: "cosmic_mythos",
            minRarity: .palmeOr,
            moodTitle: "70mm 琥珀日蝕穹頂",
            dropArchetype: .palmeMarathon,
            conditionHint: "星際與超現實｜金棕櫚特映孤本池",
            poeticTitleZH: "日蝕邊緣的七十毫米凝視",
            poeticTitleEN: "SEVENTY MILLIMETERS AT ECLIPSE",
            topScrim: 0.32,
            bottomScrim: 0.46
        ),
        PosterArtworkEntry(
            catalogNumber: 15,
            assetName: "poster_art_alpine_observatory",
            genres: [.retroSpaceOpera, .imaxGold],
            themeID: "cosmic_mythos",
            minRarity: .palmeOr,
            moodTitle: "雪嶺天文台星軌",
            dropArchetype: .palmeFlawless,
            conditionHint: "星際與超現實｜金棕櫚特映孤本池",
            poeticTitleZH: "在四千週星圖裡點亮一顆星",
            poeticTitleEN: "ONE STAR IN FOUR THOUSAND WEEKS",
            topScrim: 0.32,
            bottomScrim: 0.46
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
        dayKey: String,
        entries: [PosterArtworkEntry] = allEntries
    ) -> String {
        let rarityEligible = entries.filter { $0.minRarity.tierRank <= rarity.tierRank }
        let basePool = rarityEligible.isEmpty ? entries : rarityEligible

        let exactRarityAndArchetype = basePool.filter {
            $0.minRarity == rarity && matchedArchetypes.contains($0.dropArchetype)
        }
        let archetypePool = basePool.filter { matchedArchetypes.contains($0.dropArchetype) }
        let genrePool = basePool.filter { $0.genres.contains(genre) || $0.themeID == genre.themeID }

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

        let hash = PosterEngine.stableHash(dayKey + ":" + genre.rawValue + ":" + rarity.rawValue)
        let idx = Int(hash % UInt64(max(1, pool.count)))
        return pool[idx].assetName
    }

    public static func selectEntry(
        themeID: String,
        rarity: PosterRarity,
        matchedArchetypes: Set<PosterDropArchetype>,
        discoveredAssets: Set<String>,
        recentAssetIDs: [String],
        entries: [PosterArtworkEntry],
        seed: UInt64
    ) -> PosterArtworkEntry {
        let poolSource = entries.isEmpty ? allEntries : entries
        let rarityEligible = poolSource.filter { $0.minRarity.tierRank <= rarity.tierRank }
        let eligible = rarityEligible.isEmpty ? poolSource : rarityEligible

        let themeExactRarity = eligible.filter { $0.themeID == themeID && $0.minRarity == rarity }
        let themePool = eligible.filter { $0.themeID == themeID }
        let exactRarityAnyTheme = eligible.filter { $0.minRarity == rarity }

        let primaryPool: [PosterArtworkEntry]
        if !themeExactRarity.isEmpty {
            primaryPool = themeExactRarity
        } else if !themePool.isEmpty {
            primaryPool = themePool
        } else if !exactRarityAnyTheme.isEmpty {
            primaryPool = exactRarityAnyTheme
        } else {
            primaryPool = eligible
        }

        let notRecent = primaryPool.filter { !recentAssetIDs.contains($0.assetName) }
        let stepPool = notRecent.isEmpty ? primaryPool : notRecent
        let undiscovered = stepPool.filter { !discoveredAssets.contains($0.assetName) }
        let finalPool: [PosterArtworkEntry]
        if !undiscovered.isEmpty {
            finalPool = undiscovered
        } else {
            let archetypeHit = stepPool.filter { matchedArchetypes.contains($0.dropArchetype) }
            finalPool = archetypeHit.isEmpty ? stepPool : archetypeHit
        }

        let idx = Int(seed % UInt64(max(1, finalPool.count)))
        return finalPool[idx]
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

    private static let poeticTitlesByTheme: [String: [(zh: String, en: String, sub: String)]] = [
        "dawn_study": [
            ("《書頁停在光裡的那一小時》", "AN HOUR ON THE LIT PAGE", "晨光落在筆記本邊緣，大拇指的噪聲被關在門外。"),
            ("《百葉窗切開的第三個清晨》", "THIRD MORNING THROUGH BLINDS", "在世界還沒醒透之前，你已經替自己拍完第一場戲。"),
            ("《咖啡涼掉以前》", "BEFORE THE ESPRESSO COOLS", "沒有通知干擾的桌面，是最奢侈的清晨片場。"),
            ("《斜陽穿過橡木書廊》", "SUNBEAMS ACROSS THE OAK CORRIDOR", "把注意力收束成一束光，照在真正想記住的句子上。"),
            ("《水霧覆蓋玻璃前的靜默生長》", "STILL GROWTH BEHIND MISTED GLASS", "安靜累積的分鐘數，比任何高分貝誓言都更有重量。"),
            ("《向天窗緩緩旋升的早晨》", "ASCENDING TOWARD MORNING LIGHT", "每一段克制的空白，都讓思路向上走了一階。")
        ],
        "midnight_neon": [
            ("《雨聲替我按下了靜音》", "MUTED BY THE MIDNIGHT RAIN", "霓虹在窗外閃爍，而你選擇讓自己的大腦安靜下來。"),
            ("《霓虹熄滅前的三十分鐘》", "THIRTY MINUTES BEFORE NEON FADES", "在最容易失守的深夜時段，守住了膠捲最後一格。"),
            ("《最後一班地鐵裡的清醒者》", "AWAKE ON THE LAST SUBWAY CAR", "當演算法試圖接管深夜，你依然握著自己的鏡頭。"),
            ("《雨夜路口與未曾停留的櫥窗》", "CORNER WINDOW PAST MIDNIGHT", "看過一眼就轉身離開，才是真正的意志力剪輯。"),
            ("《把城市的喧囂留在天台之下》", "CITY NOISE BELOW THE ROOFTOP FOG", "所有紅綠閃爍都退成景深，只留下此刻的專注。")
        ],
        "nordic_silence": [
            ("《沒有演算法的海岸線》", "COASTLINE WITHOUT ALGORITHMS", "今天沒有讓滑動切碎呼吸，時間像潮水一樣完整。"),
            ("《霧氣散開前的孤橋》", "WOODEN PIER BEFORE THE MIST", "在低刺激的靜默裡，大腦重新找回長距離專注的節奏。"),
            ("《霧港燈塔校準焦距》", "LIGHTHOUSE CALIBRATING THE DAWN", "當外界噪音升起，你仍站在穩定的座標上。"),
            ("《雨窗外的無聲電車線》", "TRAMLINE IN QUIET RAIN", "把無意識的點開攔在門外，留下一捲乾淨的負片。"),
            ("《沒有演算法的黑色海岸線》", "BLACK SAND & SILVER SILENCE", "極簡不是空白，而是只保留重要鏡頭的取捨。")
        ],
        "nouvelle_vague": [
            ("《拒絕被剪輯的下午》", "THE UNCUT AFTERNOON", "把本該流向短影音的十分鐘，反手送回自己的筆記裡。"),
            ("《轉身走向書桌的背影》", "FOOTSTEPS PAST THE WET ALLEY", "每次改去讀書，都是替人生劇本奪回一頁對白。"),
            ("《為自己保留的一排空席》", "EMPTY SEATS FOR ONE PROJECTION", "關掉別人的熱鬧，才聽得見自己內心放映機的轉動。"),
            ("《大拇指起義失敗紀事》", "CHRONICLE OF A FAILED THUMB COUP", "試圖偷溜的手指被當場喊卡，片場紀律維持完好。"),
            ("《帷幕拉開前屬於自己的舞台》", "STAGE LIT BEFORE THE CURTAIN", "所有準備都是在無人鼓掌的暗處完成的。")
        ],
        "cosmic_mythos": [
            ("《在四千週星圖裡點亮一顆星》", "ONE STAR IN FOUR THOUSAND WEEKS", "這不是普通的一天，是你親手從分心裡贖回的星辰。"),
            ("《日蝕邊緣的七十毫米凝視》", "SEVENTY MILLIMETERS AT ECLIPSE", "高純度曝光抵達臨界點，暗房替你印下今日孤本。"),
            ("《穿過暗室的金棕櫚光束》", "PALME BEAM THROUGH THE DARKROOM", "連日的自律在今天匯聚成一束穿破黑暗的黃金光柱。"),
            ("《站在雲海門檻前的遠眺》", "THRESHOLD ABOVE THE SEA OF CLOUDS", "越過短暫的衝動之後，你看見了更寬闊的時間尺度。"),
            ("《極光懸停於靜水峽灣之上》", "AURORA SUSPENDED OVER STILL FJORD", "只有長時間不動搖的快門，才拍得出這道極光。")
        ]
    ]

    private static let sessionFusionFormats: [(zh: String, en: String)] = [
        ("《關於「%@」的安靜長鏡頭》", "LONG TAKE ON %@"),
        ("《寫給「%@」的一卷 35mm 底片》", "A 35MM ROLL FOR %@"),
        ("《「%@」：沒有中場休息的夜晚》", "NO INTERMISSION: %@"),
        ("《在「%@」裡校準對焦的時刻》", "FOCUSING INSIDE %@"),
        ("《「%@」與未曾被打斷的思緒》", "UNINTERRUPTED: %@")
    ]

    public static func stableHash(_ input: String) -> UInt64 {
        var hash: UInt64 = 14695981039346656037
        for byte in input.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        return hash
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    public static func equivalentExposureMinutes(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        let focusMinutes = RuleEngine.todayFocusMinutes(in: state, at: date, calendar: calendar)
        let blockedCount = RuleEngine.todayBlockedCount(in: state, at: date, calendar: calendar)
        let bonusToday = (state.dailyDoubleBonusDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false)
            ? max(0, state.dailyDoubleBonusCount)
            : 0
        return focusMinutes + bonusToday * 15 + min(15, blockedCount * 3)
    }

    public static func rarityOdds(
        equivalentMinutes: Int,
        streakDays: Int,
        daysSinceFestivalOrHigher: Int,
        daysSincePalmeOr: Int,
        redeemedComebackToday: Bool
    ) -> PosterRarityOdds {
        var w1: Double
        var w2: Double
        var w3: Double
        var w4: Double
        let bracketName: String

        if equivalentMinutes >= 120 || streakDays >= 7 {
            bracketName = "大師曝光 (≥120m / 7日連勝)"
            w1 = 0.0
            w2 = 24.0
            w3 = 53.0
            w4 = 23.0
        } else if equivalentMinutes >= 60 {
            bracketName = "深度曝光 (60–119m)"
            w1 = 12.0
            w2 = 42.0
            w3 = 38.0
            w4 = 8.0
        } else if equivalentMinutes >= 30 {
            bracketName = "標準曝光 (30–59m)"
            w1 = 40.0
            w2 = 44.0
            w3 = 14.0
            w4 = 2.0
        } else {
            bracketName = "微光曝光 (<30m)"
            w1 = 74.0
            w2 = 21.0
            w3 = 4.5
            w4 = 0.5
        }

        if redeemedComebackToday {
            w1 = max(0, w1 * 0.5)
            w3 += 10.0
            w4 += 3.0
        }

        var pityTriggered = false
        if daysSinceFestivalOrHigher >= 6 {
            w1 = 0
            w2 = 0
            w3 = max(w3, 75.0)
            w4 = max(w4, 25.0)
            pityTriggered = true
        } else if daysSinceFestivalOrHigher >= 4 {
            w3 *= 1.5
            w4 *= 1.5
        }

        if daysSincePalmeOr >= 14 {
            w4 *= 2.0
        }

        return PosterRarityOdds(
            equivalentMinutes: equivalentMinutes,
            bracketName: bracketName,
            standardWeight: w1,
            silverPrintWeight: w2,
            festivalSelectWeight: w3,
            palmeOrWeight: w4,
            pityTriggered: pityTriggered
        )
    }

    public static func drawRarity(
        odds: PosterRarityOdds,
        isSeizedNG: Bool,
        seed: UInt64,
        randomUnit: Double? = nil
    ) -> PosterRarity {
        if isSeizedNG {
            return .standard
        }
        let total = odds.standardWeight + odds.silverPrintWeight + odds.festivalSelectWeight + odds.palmeOrWeight
        guard total > 0 else { return .standard }

        let u: Double
        if let randomUnit {
            u = max(0.0, min(0.999999, randomUnit))
        } else {
            u = Double(seed % 10_000) / 10_000.0
        }

        var cursor = u * total
        if cursor < odds.standardWeight { return .standard }
        cursor -= odds.standardWeight
        if cursor < odds.silverPrintWeight { return .silverPrint }
        cursor -= odds.silverPrintWeight
        if cursor < odds.festivalSelectWeight { return .festivalSelect }
        return .palmeOr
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
        let bonusToday = (state.dailyDoubleBonusDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false)
            ? max(0, state.dailyDoubleBonusCount)
            : 0
        let emergencyCount = todayBreaches.filter { $0.outcome == .escalatedToEmergency }.count
        let soberPercent = Int(round(RuleEngine.todaySoberRatio(in: state, at: date, calendar: calendar) * 100))
        let streakDays = RuleEngine.currentStreakDays(in: state, at: date, calendar: calendar)
        let currentlySeized = state.isTonightPosterCurrentlySeized(at: date, calendar: calendar)
        let redeemedComebackToday = state.cinemaArchive.posters.contains {
            $0.dayKey == dayKey(for: date, calendar: calendar) && $0.redeemedAt != nil
        }

        let eqMinutes = focusMinutes + bonusToday * 15 + min(15, blockedCount * 3)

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
        if streakDays >= 7 && !currentlySeized {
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
            equivalentMinutes: eqMinutes,
            focusSessions: focusSessions,
            blockedCount: blockedCount,
            studyRedirectCount: studyRedirectCount,
            doubleBonusCountToday: bonusToday,
            emergencyCount: emergencyCount,
            soberPercent: soberPercent,
            streakDays: streakDays,
            isSeizedNG: currentlySeized,
            redeemedComebackToday: redeemedComebackToday,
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

        let hasUnredeemedNG = state.isTonightPosterCurrentlySeized(at: date, calendar: calendar)
            || state.cinemaArchive.posters.contains { $0.isSeizedNG }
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
        let seed = Int(stableHash(key) % 1000) + focusSessions + blockedCount
        let sticker = stickers[seed % stickers.count]

        let note: String
        if focusMinutes >= 45 {
            note = "今日片場曝光紮實，今晚進暗房有機會沖洗出高稀有度孤本。"
        } else if blockedCount >= 2 {
            note = "成功守住 \(blockedCount) 次大拇指突襲，已轉化為今晚暗房曝光加權。"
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

    public static func selectThemeForTonight(
        in state: PhonebiaState,
        perf: PosterPerformanceSnapshot,
        availableThemes: [PosterThemeDefinition],
        rarity: PosterRarity,
        dayKey: String,
        at date: Date = Date(),
        calendar: Calendar = .current,
        randomUnit: Double? = nil
    ) -> PosterThemeDefinition {
        let themes = availableThemes.isEmpty ? PosterThemeDefinition.builtInThemes : availableThemes
        let lastThemeID = state.cinemaArchive.recentThemeIDs.first ?? state.cinemaArchive.posters.first?.themeID

        var preferredIDs: [String] = []
        if rarity == .palmeOr || perf.streakDays >= 5 || perf.equivalentMinutes >= 120 {
            preferredIDs.append("cosmic_mythos")
        }
        if perf.studyRedirectCount >= 1 || perf.blockedCount >= 3 {
            preferredIDs.append("nouvelle_vague")
        }
        let hour = calendar.component(.hour, from: date)
        if hour >= 21 || hour < 5 || perf.matchedArchetypes.contains(.midnightWatch) {
            preferredIDs.append("midnight_neon")
        }
        if perf.matchedArchetypes.contains(.morningPremiere) {
            preferredIDs.append("dawn_study")
        }
        if perf.soberPercent >= 95 && perf.focusMinutes >= 45 {
            preferredIDs.append("nordic_silence")
        }
        if preferredIDs.isEmpty {
            preferredIDs = themes.map(\.id)
        }

        let seed = stableHash("\(dayKey):theme:\(perf.equivalentMinutes):\(perf.blockedCount):\(state.cinemaArchive.posters.count)")
        let u = randomUnit ?? (Double(seed % 1000) / 1000.0)

        // 80% situational theme pool, 20% cross-pool surprise avoiding yesterday's theme
        let candidateIDs: [String]
        if u < 0.80 {
            let nonRepeat = preferredIDs.filter { $0 != lastThemeID }
            candidateIDs = nonRepeat.isEmpty ? preferredIDs : nonRepeat
        } else {
            let other = themes.map(\.id).filter { $0 != lastThemeID }
            candidateIDs = other.isEmpty ? themes.map(\.id) : other
        }

        let pickedID = candidateIDs[Int(seed % UInt64(max(1, candidateIDs.count)))]
        return PosterThemeDefinition.resolved(forThemeID: pickedID, in: themes)
    }

    public static func selectLayoutTemplate(
        for rarity: PosterRarity,
        avoiding lastTemplate: PosterLayoutTemplate?,
        seed: UInt64
    ) -> PosterLayoutTemplate {
        let pool: [PosterLayoutTemplate]
        switch rarity {
        case .standard:
            pool = [.centeredMinimalOculus, .letterboxWidescreen]
        case .silverPrint:
            pool = [.swissGridEditorial, .boldTypographicFullbleed, .centeredMinimalOculus]
        case .festivalSelect:
            pool = [.archivalTicketStub, .swissGridEditorial, .letterboxWidescreen]
        case .palmeOr:
            pool = [.festivalLaurelSpotlight, .archivalTicketStub]
        }
        let filtered = pool.filter { $0.canonicalLayout != lastTemplate?.canonicalLayout }
        let candidates = filtered.isEmpty ? pool : filtered
        return candidates[Int(seed % UInt64(max(1, candidates.count)))]
    }

    public static func generatePoeticTitleAndSubtitle(
        in state: PhonebiaState,
        themeID: String,
        artworkEntry: PosterArtworkEntry?,
        perf: PosterPerformanceSnapshot,
        at date: Date = Date(),
        calendar: Calendar = .current,
        seed: UInt64
    ) -> (title: String, englishTitle: String, subtitle: String) {
        let todayReels = state.completedFocusReels
            .filter { calendar.isDate($0.startedAt, inSameDayAs: date) }
            .sorted { $0.durationMinutes > $1.durationMinutes }

        if let topReel = todayReels.first,
           !topReel.title.isEmpty,
           !topReel.title.hasPrefix("無題場次") {
            let fusedTitles = sessionFusionFormats.map { fmt -> (zh: String, en: String, sub: String) in
                let zhTitle = String(format: fmt.zh, topReel.title)
                let enTitle = String(format: fmt.en, topReel.title.uppercased())
                return (zhTitle, enTitle, "今日累計 \(perf.focusMinutes)m 片場曝光，擊退 \(perf.blockedCount) 次分心誘惑。")
            }
            let recentSet = Set(state.cinemaArchive.recentTitleHistory)
            let fresh = fusedTitles.filter { !recentSet.contains($0.zh) }
            if let chosen = fresh.isEmpty ? nil : fresh[Int(seed % UInt64(fresh.count))] {
                return (chosen.zh, chosen.en, chosen.sub)
            }
        }

        var bank: [(zh: String, en: String, sub: String)] = []
        var seenTitles = Set<String>()
        var orderedThemeIDs = [themeID]
        orderedThemeIDs.append(contentsOf: poeticTitlesByTheme.keys.sorted().filter { $0 != themeID })
        for themeID in orderedThemeIDs {
            guard let themeBank = poeticTitlesByTheme[themeID] else { continue }
            for candidate in themeBank where seenTitles.insert(candidate.zh).inserted {
                bank.append(candidate)
            }
        }
        for entry in PosterArtworkCatalog.allEntries {
            if let entryZH = entry.poeticTitleZH,
               let entryEN = entry.poeticTitleEN,
               seenTitles.insert("《\(entryZH)》").inserted {
                bank.append((
                    "《\(entryZH)》",
                    entryEN,
                    "當日等價曝光 \(perf.equivalentMinutes)m · 清醒佔比 \(perf.soberPercent)%。"
                ))
            }
        }
        if let entryZH = artworkEntry?.poeticTitleZH,
           let entryEN = artworkEntry?.poeticTitleEN {
            let artworkPair = ("《\(entryZH)》", entryEN, "當日等價曝光 \(perf.equivalentMinutes)m · 清醒佔比 \(perf.soberPercent)%。")
            if seenTitles.insert(artworkPair.0).inserted {
                bank.insert(artworkPair, at: 0)
            }
        }

        let recentSet = Set(state.cinemaArchive.recentTitleHistory)
        let fresh = bank.filter { !recentSet.contains($0.zh) }
        let pool = fresh.isEmpty ? bank : fresh
        let chosen = pool[Int(seed % UInt64(max(1, pool.count)))]
        return (chosen.zh, chosen.en, chosen.sub)
    }

    public static func generateTitleAndSubtitle(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> (title: String, subtitle: String) {
        let perf = evaluatePerformanceSnapshot(in: state, at: date, calendar: calendar)
        let key = dayKey(for: date, calendar: calendar)
        let seed = stableHash("\(key):legacyTitle:\(perf.focusMinutes)")
        let poetic = generatePoeticTitleAndSubtitle(
            in: state,
            themeID: "dawn_study",
            artworkEntry: nil,
            perf: perf,
            at: date,
            calendar: calendar,
            seed: seed
        )
        return (poetic.title, poetic.subtitle)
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
        catalogEntries: [PosterArtworkEntry]? = nil,
        themes: [PosterThemeDefinition]? = nil,
        useWeightedGacha: Bool = true,
        at date: Date = Date(),
        calendar: Calendar = .current,
        randomUnit: Double? = nil
    ) -> CinemaPoster {
        let key = dayKey(for: date, calendar: calendar)
        let perf = evaluatePerformanceSnapshot(in: state, at: date, calendar: calendar)
        let allThemes = themes ?? PosterThemeDefinition.builtInThemes
        let entries = catalogEntries ?? PosterArtworkCatalog.allEntries

        let entropySeed = stableHash("\(key):\(state.cinemaArchive.posters.count):\(perf.equivalentMinutes):\(perf.blockedCount):\(perf.focusSessions)")

        let odds = rarityOdds(
            equivalentMinutes: perf.equivalentMinutes,
            streakDays: perf.streakDays,
            daysSinceFestivalOrHigher: state.cinemaArchive.daysSinceFestivalOrHigher,
            daysSincePalmeOr: state.cinemaArchive.daysSincePalmeOr,
            redeemedComebackToday: perf.redeemedComebackToday
        )

        let rarity: PosterRarity
        if useWeightedGacha {
            rarity = drawRarity(odds: odds, isSeizedNG: perf.isSeizedNG, seed: entropySeed, randomUnit: randomUnit)
        } else {
            rarity = evaluateRarity(
                focusMinutes: perf.focusMinutes,
                blockedCount: perf.blockedCount,
                soberPercent: perf.soberPercent,
                streakDays: perf.streakDays,
                isSeizedNG: perf.isSeizedNG
            )
        }

        let chosenTheme: PosterThemeDefinition
        let chosenStyle: PosterGenreStyle
        if let preferredStyle {
            chosenStyle = preferredStyle
            chosenTheme = PosterThemeDefinition.resolved(forThemeID: preferredStyle.themeID, in: allThemes)
        } else {
            chosenTheme = selectThemeForTonight(
                in: state,
                perf: perf,
                availableThemes: allThemes,
                rarity: rarity,
                dayKey: key,
                at: date,
                calendar: calendar,
                randomUnit: randomUnit
            )
            chosenStyle = PosterGenreStyle.fromThemeID(chosenTheme.id)
        }

        let lastTemplate = state.cinemaArchive.posters.first?.layoutTemplate
        let chosenTemplate = preferredTemplate ?? selectLayoutTemplate(
            for: rarity,
            avoiding: lastTemplate,
            seed: entropySeed &+ 17
        )

        let chosenEntry = PosterArtworkCatalog.selectEntry(
            themeID: chosenTheme.id,
            rarity: rarity,
            matchedArchetypes: perf.matchedArchetypes,
            discoveredAssets: state.cinemaArchive.discoveredArtworks,
            recentAssetIDs: state.cinemaArchive.recentAssetIDs,
            entries: entries,
            seed: entropySeed &+ 31
        )
        let isNewDiscovery = !perf.isSeizedNG && !state.cinemaArchive.discoveredArtworks.contains(chosenEntry.assetName)

        let copy = generatePoeticTitleAndSubtitle(
            in: state,
            themeID: chosenTheme.id,
            artworkEntry: chosenEntry,
            perf: perf,
            at: date,
            calendar: calendar,
            seed: entropySeed &+ 53
        )

        let serialNum = state.cinemaArchive.posters.count + 1
        let serial = String(format: "NO. %03d", serialNum)
        let credit = "導演：你｜擊退誘惑 \(perf.blockedCount) 次｜等價曝光 \(perf.equivalentMinutes) 分鐘"
        let bonusNote = perf.doubleBonusCountToday > 0 ? "（含導流 +\(perf.doubleBonusCountToday * 15)m）" : ""
        let pityNote = odds.pityTriggered ? " · 保底觸發" : ""
        let originSummary = "抽自【\(chosenTheme.displayName)】主題池 · 等價曝光 \(perf.equivalentMinutes)m\(bonusNote)\(pityNote)"

        return CinemaPoster(
            dayKey: key,
            createdAt: date,
            title: copy.title,
            englishTitle: copy.englishTitle,
            subtitle: copy.subtitle,
            directorCredit: credit,
            layoutTemplate: chosenTemplate,
            genreStyle: chosenStyle,
            themeID: chosenTheme.id,
            themeDisplayName: chosenTheme.displayName,
            rarity: rarity,
            artworkAssetName: chosenEntry.assetName,
            artworkURLString: chosenEntry.remoteURLString,
            editionSerial: serial,
            drawOriginSummary: originSummary,
            topScrimOpacity: chosenEntry.topScrim,
            bottomScrimOpacity: chosenEntry.bottomScrim,
            isLightTop: chosenEntry.isLightTop,
            isNewDiscovery: isNewDiscovery,
            focusMinutes: perf.focusMinutes,
            blockedCount: perf.blockedCount,
            soberPercent: perf.soberPercent,
            isSeizedNG: perf.isSeizedNG,
            redeemedAt: nil
        )
    }
}
