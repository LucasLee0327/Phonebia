import Foundation

public enum PosterRarity: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case standard = "standard"
    case silverPrint = "silverPrint"
    case festivalSelect = "festivalSelect"
    case palmeOr = "palmeOr"

    public var id: String { rawValue }

    public var tierRank: Int {
        switch self {
        case .standard: return 1
        case .silverPrint: return 2
        case .festivalSelect: return 3
        case .palmeOr: return 4
        }
    }

    public var displayName: String {
        switch self {
        case .standard: return "35mm 典藏"
        case .silverPrint: return "銀鹽手洗"
        case .festivalSelect: return "影展競賽"
        case .palmeOr: return "金棕櫚特映"
        }
    }

    public var englishBadge: String {
        switch self {
        case .standard: return "ARCHIVE 35MM"
        case .silverPrint: return "SILVER PRINT"
        case .festivalSelect: return "OFFICIAL SELECTION"
        case .palmeOr: return "PALME D'OR"
        }
    }

    public var editionCode: String {
        switch self {
        case .standard: return "ED. I"
        case .silverPrint: return "ED. II"
        case .festivalSelect: return "ED. III"
        case .palmeOr: return "ED. IV"
        }
    }

    public var accentHex: String {
        switch self {
        case .standard: return "9B958C"
        case .silverPrint: return "E2DCD0"
        case .festivalSelect: return "D9A74A"
        case .palmeOr: return "F3C86A"
        }
    }

    public var criteriaDescription: String {
        switch self {
        case .standard: return "獨立書店攝影明信片｜素雅細顆粒 35mm 底片質感"
        case .silverPrint: return "暗房手工印樣｜解鎖藝廊白框／智慧直書與曝光參數水印"
        case .festivalSelect: return "影展官方入選｜解鎖雙桂冠金印、電影票根與傾斜反光"
        case .palmeOr: return "70mm 鎮館孤本｜專屬 IMAX 燙金流光、流水編號與封蠟章"
        }
    }
}

public struct PosterThemeDefinition: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var displayName: String
    public var englishTag: String
    public var description: String
    public var bgTopHex: String
    public var bgBottomHex: String
    public var accentHex: String
    public var secondaryAccentHex: String
    public var inkHex: String

    public init(
        id: String,
        displayName: String,
        englishTag: String,
        description: String = "",
        bgTopHex: String = "151412",
        bgBottomHex: String = "0B0B0A",
        accentHex: String = "D9A74A",
        secondaryAccentHex: String = "68A691",
        inkHex: String = "F2ECE1"
    ) {
        self.id = id
        self.displayName = displayName
        self.englishTag = englishTag
        self.description = description
        self.bgTopHex = bgTopHex
        self.bgBottomHex = bgBottomHex
        self.accentHex = accentHex
        self.secondaryAccentHex = secondaryAccentHex
        self.inkHex = inkHex
    }

    public static let builtInThemes: [PosterThemeDefinition] = [
        PosterThemeDefinition(
            id: "dawn_study",
            displayName: "晨光與書房",
            englishTag: "DAWN & STUDY",
            description: "上午開拍、穩定專注與清晨日光的靜謐構圖。",
            bgTopHex: "1B1510",
            bgBottomHex: "0A0806",
            accentHex: "E5A93C",
            secondaryAccentHex: "D97706",
            inkHex: "F4EDE0"
        ),
        PosterThemeDefinition(
            id: "midnight_neon",
            displayName: "雨夜與霓虹",
            englishTag: "MIDNIGHT NEON",
            description: "深夜守望、雨夜城市霓虹與凌晨清醒的電影光影。",
            bgTopHex: "07141C",
            bgBottomHex: "190B14",
            accentHex: "0F766E",
            secondaryAccentHex: "F43F5E",
            inkHex: "F4EDE0"
        ),
        PosterThemeDefinition(
            id: "nordic_silence",
            displayName: "荒原與靜海",
            englishTag: "NORDIC SILENCE",
            description: "長鏡頭專注與高純度清醒日的極簡海天留白。",
            bgTopHex: "151A1C",
            bgBottomHex: "0B0E10",
            accentHex: "A7B8B2",
            secondaryAccentHex: "64748B",
            inkHex: "F4EDE0"
        ),
        PosterThemeDefinition(
            id: "nouvelle_vague",
            displayName: "新浪潮與劇場",
            englishTag: "NOUVELLE VAGUE",
            description: "高反差黑白銀鹽、學習導流與擊退誘惑的劇場瞬間。",
            bgTopHex: "121212",
            bgBottomHex: "050505",
            accentHex: "E5E5E5",
            secondaryAccentHex: "737373",
            inkHex: "FAFAFA"
        ),
        PosterThemeDefinition(
            id: "cosmic_mythos",
            displayName: "星際與超現實",
            englishTag: "COSMIC MYTHOS",
            description: "連勝里程碑與 70mm 金棕櫚特映的宏大奇觀底片。",
            bgTopHex: "140D22",
            bgBottomHex: "060503",
            accentHex: "F3C86A",
            secondaryAccentHex: "38BDF8",
            inkHex: "F4EDE0"
        )
    ]

    public static func resolved(forThemeID id: String?, in themes: [PosterThemeDefinition] = builtInThemes) -> PosterThemeDefinition {
        if let id, let match = themes.first(where: { $0.id == id }) {
            return match
        }
        return builtInThemes[0]
    }
}

public enum PosterGenreStyle: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case kodakWarmDoc = "kodakWarmDoc"
    case nordicMinimal = "nordicMinimal"
    case midnightNeon = "midnightNeon"
    case imaxGold = "imaxGold"
    case frenchNewWave = "frenchNewWave"
    case retroSpaceOpera = "retroSpaceOpera"

    public var id: String { rawValue }

    public var themeID: String {
        switch self {
        case .kodakWarmDoc: return "dawn_study"
        case .nordicMinimal: return "nordic_silence"
        case .midnightNeon: return "midnight_neon"
        case .frenchNewWave: return "nouvelle_vague"
        case .imaxGold, .retroSpaceOpera: return "cosmic_mythos"
        }
    }

    public static func fromThemeID(_ themeID: String) -> PosterGenreStyle {
        switch themeID {
        case "dawn_study": return .kodakWarmDoc
        case "nordic_silence": return .nordicMinimal
        case "midnight_neon": return .midnightNeon
        case "nouvelle_vague": return .frenchNewWave
        case "cosmic_mythos": return .imaxGold
        default: return .kodakWarmDoc
        }
    }

    public var displayName: String {
        switch self {
        case .kodakWarmDoc: return "柯達暖金紀實"
        case .nordicMinimal: return "北歐極簡詩意"
        case .midnightNeon: return "凌晨守夜人"
        case .imaxGold: return "IMAX 燙金特展版"
        case .frenchNewWave: return "法式新浪潮黑白"
        case .retroSpaceOpera: return "復古太空歌劇"
        }
    }

    public var englishTag: String {
        switch self {
        case .kodakWarmDoc: return "KODAK 2383 WARM"
        case .nordicMinimal: return "NORDIC POETICS"
        case .midnightNeon: return "MIDNIGHT NEON"
        case .imaxGold: return "IMAX GOLD EDITION"
        case .frenchNewWave: return "NOUVELLE VAGUE"
        case .retroSpaceOpera: return "RETRO SPACE OPERA"
        }
    }

    public var unlockRequirement: String {
        switch self {
        case .kodakWarmDoc, .nordicMinimal:
            return "常駐流派（初始解鎖）"
        case .midnightNeon:
            return "00:00–03:00 零破戒解鎖"
        case .imaxGold:
            return "連續 7 天無未贖回 NG 解鎖"
        case .frenchNewWave:
            return "衝動導流學習 App 達 5 次解鎖"
        case .retroSpaceOpera:
            return "累計開拍專注滿 10 小時解鎖"
        }
    }

    public var isDefaultUnlocked: Bool {
        self == .kodakWarmDoc || self == .nordicMinimal
    }

    public var bgTopHex: String {
        switch self {
        case .kodakWarmDoc: return "1B1510"
        case .nordicMinimal: return "151A1C"
        case .midnightNeon: return "07141C"
        case .imaxGold: return "141008"
        case .frenchNewWave: return "121212"
        case .retroSpaceOpera: return "140D22"
        }
    }

    public var bgBottomHex: String {
        switch self {
        case .kodakWarmDoc: return "0A0806"
        case .nordicMinimal: return "0B0E10"
        case .midnightNeon: return "190B14"
        case .imaxGold: return "060503"
        case .frenchNewWave: return "050505"
        case .retroSpaceOpera: return "080D1A"
        }
    }

    public var accentHex: String {
        switch self {
        case .kodakWarmDoc: return "E5A93C"
        case .nordicMinimal: return "A7B8B2"
        case .midnightNeon: return "0F766E"
        case .imaxGold: return "FACC15"
        case .frenchNewWave: return "E5E5E5"
        case .retroSpaceOpera: return "F97316"
        }
    }

    public var secondaryAccentHex: String {
        switch self {
        case .kodakWarmDoc: return "D97706"
        case .nordicMinimal: return "64748B"
        case .midnightNeon: return "F43F5E"
        case .imaxGold: return "E5A93C"
        case .frenchNewWave: return "737373"
        case .retroSpaceOpera: return "38BDF8"
        }
    }

    public var inkHex: String {
        switch self {
        case .frenchNewWave: return "FAFAFA"
        default: return "F4EDE0"
        }
    }
}

public enum CanonicalPosterLayout: String, Codable, CaseIterable, Hashable, Sendable {
    case criterionClassic
    case anamorphicWidescreen
    case taipeiVerticalSpine
    case swissGalleryMatting
    case premiereTicketStub
    case imaxPalmeEdition

    public var displayName: String {
        switch self {
        case .criterionClassic: return "極簡劇照"
        case .anamorphicWidescreen: return "寬銀幕 2.39:1"
        case .taipeiVerticalSpine: return "智慧直書典藏"
        case .swissGalleryMatting: return "瑞士藝廊白框"
        case .premiereTicketStub: return "首映電影票根"
        case .imaxPalmeEdition: return "70mm 金棕櫚典藏"
        }
    }
}

public enum PosterLayoutTemplate: Int, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case centeredMinimalOculus = 1
    case tealOrangeSplit = 2
    case diagonalStillFrame = 3
    case boldTypographicFullbleed = 4
    case vintageDuotonePrint = 5
    case letterboxWidescreen = 6
    case swissGridEditorial = 7
    case filmContactSheet = 8
    case archivalTicketStub = 9
    case festivalLaurelSpotlight = 10

    public var id: Int { rawValue }

    public var canonicalLayout: CanonicalPosterLayout {
        switch self {
        case .centeredMinimalOculus, .tealOrangeSplit, .diagonalStillFrame, .vintageDuotonePrint:
            return .criterionClassic
        case .letterboxWidescreen:
            return .anamorphicWidescreen
        case .boldTypographicFullbleed:
            return .taipeiVerticalSpine
        case .swissGridEditorial, .filmContactSheet:
            return .swissGalleryMatting
        case .archivalTicketStub:
            return .premiereTicketStub
        case .festivalLaurelSpotlight:
            return .imaxPalmeEdition
        }
    }

    public var displayName: String {
        canonicalLayout.displayName
    }
}

public struct PosterRarityOdds: Hashable, Sendable {
    public let equivalentMinutes: Int
    public let bracketName: String
    public let standardWeight: Double
    public let silverPrintWeight: Double
    public let festivalSelectWeight: Double
    public let palmeOrWeight: Double
    public let pityTriggered: Bool

    public init(
        equivalentMinutes: Int,
        bracketName: String,
        standardWeight: Double,
        silverPrintWeight: Double,
        festivalSelectWeight: Double,
        palmeOrWeight: Double,
        pityTriggered: Bool = false
    ) {
        self.equivalentMinutes = equivalentMinutes
        self.bracketName = bracketName
        self.standardWeight = standardWeight
        self.silverPrintWeight = silverPrintWeight
        self.festivalSelectWeight = festivalSelectWeight
        self.palmeOrWeight = palmeOrWeight
        self.pityTriggered = pityTriggered
    }

    public func percentage(for rarity: PosterRarity) -> Double {
        let total = max(0.0001, standardWeight + silverPrintWeight + festivalSelectWeight + palmeOrWeight)
        let w: Double
        switch rarity {
        case .standard: w = standardWeight
        case .silverPrint: w = silverPrintWeight
        case .festivalSelect: w = festivalSelectWeight
        case .palmeOr: w = palmeOrWeight
        }
        return (w / total) * 100.0
    }
}

public struct DailiesCard: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var dayKey: String
    public var createdAt: Date
    public var focusMinutes: Int
    public var focusSessions: Int
    public var blockedCount: Int
    public var stickerTitle: String
    public var stickerSymbol: String
    public var note: String

    public init(
        id: UUID = UUID(),
        dayKey: String,
        createdAt: Date = Date(),
        focusMinutes: Int,
        focusSessions: Int,
        blockedCount: Int,
        stickerTitle: String,
        stickerSymbol: String,
        note: String
    ) {
        self.id = id
        self.dayKey = dayKey
        self.createdAt = createdAt
        self.focusMinutes = focusMinutes
        self.focusSessions = focusSessions
        self.blockedCount = blockedCount
        self.stickerTitle = stickerTitle
        self.stickerSymbol = stickerSymbol
        self.note = note
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.dayKey = try container.decode(String.self, forKey: .dayKey)
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        self.focusMinutes = try container.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? 0
        self.focusSessions = try container.decodeIfPresent(Int.self, forKey: .focusSessions) ?? 0
        self.blockedCount = try container.decodeIfPresent(Int.self, forKey: .blockedCount) ?? 0
        self.stickerTitle = try container.decodeIfPresent(String.self, forKey: .stickerTitle) ?? "金馬場記板"
        self.stickerSymbol = try container.decodeIfPresent(String.self, forKey: .stickerSymbol) ?? "clapperboard.fill"
        self.note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
    }
}

public struct CinemaPoster: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var dayKey: String
    public var createdAt: Date
    public var title: String
    public var englishTitle: String?
    public var subtitle: String
    public var directorCredit: String
    public var layoutTemplate: PosterLayoutTemplate
    public var genreStyle: PosterGenreStyle
    public var themeID: String?
    public var themeDisplayName: String?
    public var rarity: PosterRarity
    public var artworkAssetName: String?
    public var artworkURLString: String?
    public var editionSerial: String?
    public var drawOriginSummary: String?
    public var topScrimOpacity: Double?
    public var bottomScrimOpacity: Double?
    public var isLightTop: Bool?
    public var isNewDiscovery: Bool?
    public var focusMinutes: Int
    public var blockedCount: Int
    public var soberPercent: Int
    public var isSeizedNG: Bool
    public var redeemedAt: Date?

    public init(
        id: UUID = UUID(),
        dayKey: String,
        createdAt: Date = Date(),
        title: String,
        englishTitle: String? = nil,
        subtitle: String,
        directorCredit: String,
        layoutTemplate: PosterLayoutTemplate,
        genreStyle: PosterGenreStyle,
        themeID: String? = nil,
        themeDisplayName: String? = nil,
        rarity: PosterRarity = .standard,
        artworkAssetName: String? = nil,
        artworkURLString: String? = nil,
        editionSerial: String? = nil,
        drawOriginSummary: String? = nil,
        topScrimOpacity: Double? = nil,
        bottomScrimOpacity: Double? = nil,
        isLightTop: Bool? = nil,
        isNewDiscovery: Bool? = nil,
        focusMinutes: Int,
        blockedCount: Int,
        soberPercent: Int,
        isSeizedNG: Bool = false,
        redeemedAt: Date? = nil
    ) {
        self.id = id
        self.dayKey = dayKey
        self.createdAt = createdAt
        self.title = title
        self.englishTitle = englishTitle
        self.subtitle = subtitle
        self.directorCredit = directorCredit
        self.layoutTemplate = layoutTemplate
        self.genreStyle = genreStyle
        self.themeID = themeID ?? genreStyle.themeID
        self.themeDisplayName = themeDisplayName ?? PosterThemeDefinition.resolved(forThemeID: themeID ?? genreStyle.themeID).displayName
        self.rarity = rarity
        self.artworkAssetName = artworkAssetName
        self.artworkURLString = artworkURLString
        self.editionSerial = editionSerial
        self.drawOriginSummary = drawOriginSummary
        self.topScrimOpacity = topScrimOpacity
        self.bottomScrimOpacity = bottomScrimOpacity
        self.isLightTop = isLightTop
        self.isNewDiscovery = isNewDiscovery
        self.focusMinutes = focusMinutes
        self.blockedCount = blockedCount
        self.soberPercent = soberPercent
        self.isSeizedNG = isSeizedNG
        self.redeemedAt = redeemedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.dayKey = try container.decode(String.self, forKey: .dayKey)
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        self.title = try container.decodeIfPresent(String.self, forKey: .title) ?? "《35mm 的安靜白晝》"
        self.englishTitle = try container.decodeIfPresent(String.self, forKey: .englishTitle)
        self.subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle) ?? ""
        self.directorCredit = try container.decodeIfPresent(String.self, forKey: .directorCredit) ?? ""
        self.layoutTemplate = try container.decodeIfPresent(PosterLayoutTemplate.self, forKey: .layoutTemplate) ?? .centeredMinimalOculus
        let decodedStyle = try container.decodeIfPresent(PosterGenreStyle.self, forKey: .genreStyle) ?? .kodakWarmDoc
        self.genreStyle = decodedStyle
        let resolvedThemeID = try container.decodeIfPresent(String.self, forKey: .themeID) ?? decodedStyle.themeID
        self.themeID = resolvedThemeID
        self.themeDisplayName = try container.decodeIfPresent(String.self, forKey: .themeDisplayName)
            ?? PosterThemeDefinition.resolved(forThemeID: resolvedThemeID).displayName
        self.rarity = try container.decodeIfPresent(PosterRarity.self, forKey: .rarity) ?? .standard
        self.artworkAssetName = try container.decodeIfPresent(String.self, forKey: .artworkAssetName)
        self.artworkURLString = try container.decodeIfPresent(String.self, forKey: .artworkURLString)
        self.editionSerial = try container.decodeIfPresent(String.self, forKey: .editionSerial)
        self.drawOriginSummary = try container.decodeIfPresent(String.self, forKey: .drawOriginSummary)
        self.topScrimOpacity = try container.decodeIfPresent(Double.self, forKey: .topScrimOpacity)
        self.bottomScrimOpacity = try container.decodeIfPresent(Double.self, forKey: .bottomScrimOpacity)
        self.isLightTop = try container.decodeIfPresent(Bool.self, forKey: .isLightTop)
        self.isNewDiscovery = try container.decodeIfPresent(Bool.self, forKey: .isNewDiscovery)
        self.focusMinutes = try container.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? 0
        self.blockedCount = try container.decodeIfPresent(Int.self, forKey: .blockedCount) ?? 0
        self.soberPercent = try container.decodeIfPresent(Int.self, forKey: .soberPercent) ?? 100
        self.isSeizedNG = try container.decodeIfPresent(Bool.self, forKey: .isSeizedNG) ?? false
        self.redeemedAt = try container.decodeIfPresent(Date.self, forKey: .redeemedAt)
    }

    public var resolvedThemeDefinition: PosterThemeDefinition {
        PosterThemeDefinition.resolved(forThemeID: themeID ?? genreStyle.themeID)
    }
}

public enum PosterDropArchetype: String, Codable, CaseIterable, Hashable, Sendable {
    case dailyStandard = "dailyStandard"
    case morningPremiere = "morningPremiere"
    case calmEvening = "calmEvening"
    case studyRedirect = "studyRedirect"
    case impulseBreaker = "impulseBreaker"
    case midnightWatch = "midnightWatch"
    case zeroBreachDay = "zeroBreachDay"
    case marathonReel = "marathonReel"
    case comebackWin = "comebackWin"
    case deepFocusMaster = "deepFocusMaster"
    case scholarRedemption = "scholarRedemption"
    case palmeStreak = "palmeStreak"
    case palmeMarathon = "palmeMarathon"
    case palmeFlawless = "palmeFlawless"
}

public struct CinemaArchiveState: Codable, Hashable, Sendable {
    public var dailiesCards: [DailiesCard]
    public var posters: [CinemaPoster]
    public var unlockedStyles: Set<String>
    public var discoveredArtworks: Set<String>
    public var daysSinceFestivalOrHigher: Int
    public var daysSincePalmeOr: Int
    public var recentTitleHistory: [String]
    public var recentThemeIDs: [String]
    public var recentAssetIDs: [String]

    public init(
        dailiesCards: [DailiesCard] = [],
        posters: [CinemaPoster] = [],
        unlockedStyles: Set<String> = [
            PosterGenreStyle.kodakWarmDoc.rawValue,
            PosterGenreStyle.nordicMinimal.rawValue
        ],
        discoveredArtworks: Set<String> = [],
        daysSinceFestivalOrHigher: Int = 0,
        daysSincePalmeOr: Int = 0,
        recentTitleHistory: [String] = [],
        recentThemeIDs: [String] = [],
        recentAssetIDs: [String] = []
    ) {
        self.dailiesCards = dailiesCards
        self.posters = posters
        self.unlockedStyles = unlockedStyles.union([
            PosterGenreStyle.kodakWarmDoc.rawValue,
            PosterGenreStyle.nordicMinimal.rawValue
        ])
        let posterAssets = Set(posters.filter { !$0.isSeizedNG }.compactMap(\.artworkAssetName))
        self.discoveredArtworks = discoveredArtworks.union(posterAssets)
        self.daysSinceFestivalOrHigher = max(0, daysSinceFestivalOrHigher)
        self.daysSincePalmeOr = max(0, daysSincePalmeOr)
        self.recentTitleHistory = recentTitleHistory
        self.recentThemeIDs = recentThemeIDs
        self.recentAssetIDs = recentAssetIDs
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.dailiesCards = try container.decodeIfPresent([DailiesCard].self, forKey: .dailiesCards) ?? []
        self.posters = try container.decodeIfPresent([CinemaPoster].self, forKey: .posters) ?? []
        let decodedStyles = try container.decodeIfPresent(Set<String>.self, forKey: .unlockedStyles) ?? []
        self.unlockedStyles = decodedStyles.union([
            PosterGenreStyle.kodakWarmDoc.rawValue,
            PosterGenreStyle.nordicMinimal.rawValue
        ])
        let decodedArtworks = try container.decodeIfPresent(Set<String>.self, forKey: .discoveredArtworks) ?? []
        let posterAssets = Set(self.posters.filter { !$0.isSeizedNG }.compactMap(\.artworkAssetName))
        self.discoveredArtworks = decodedArtworks.union(posterAssets)
        self.daysSinceFestivalOrHigher = max(0, try container.decodeIfPresent(Int.self, forKey: .daysSinceFestivalOrHigher) ?? 0)
        self.daysSincePalmeOr = max(0, try container.decodeIfPresent(Int.self, forKey: .daysSincePalmeOr) ?? 0)
        self.recentTitleHistory = try container.decodeIfPresent([String].self, forKey: .recentTitleHistory) ?? []
        self.recentThemeIDs = try container.decodeIfPresent([String].self, forKey: .recentThemeIDs) ?? []
        self.recentAssetIDs = try container.decodeIfPresent([String].self, forKey: .recentAssetIDs) ?? []
    }
}
