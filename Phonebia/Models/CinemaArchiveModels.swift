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
        case .standard: return "完成當日基礎片場記錄"
        case .silverPrint: return "專注 ≥ 45 分鐘且清醒佔比 ≥ 85%"
        case .festivalSelect: return "專注 ≥ 90 分鐘、清醒 ≥ 92% 且擊退誘惑"
        case .palmeOr: return "專注 ≥ 150 分鐘、零未贖回 NG 且清醒 ≥ 95%（或 7 日連拍）"
        }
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

    public var displayName: String {
        switch self {
        case .centeredMinimalOculus: return "01 置中極簡圓框"
        case .tealOrangeSplit: return "02 上下分割青橙"
        case .diagonalStillFrame: return "03 對角斜切劇照"
        case .boldTypographicFullbleed: return "04 大字滿版文字"
        case .vintageDuotonePrint: return "05 復古雙色印刷"
        case .letterboxWidescreen: return "06 寬銀幕上下遮幅"
        case .swissGridEditorial: return "07 瑞士網格雜誌"
        case .filmContactSheet: return "08 底片印樣格子"
        case .archivalTicketStub: return "09 電影票根存根"
        case .festivalLaurelSpotlight: return "10 影展桂冠聚光"
        }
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
    public var subtitle: String
    public var directorCredit: String
    public var layoutTemplate: PosterLayoutTemplate
    public var genreStyle: PosterGenreStyle
    public var rarity: PosterRarity
    public var artworkAssetName: String?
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
        subtitle: String,
        directorCredit: String,
        layoutTemplate: PosterLayoutTemplate,
        genreStyle: PosterGenreStyle,
        rarity: PosterRarity = .standard,
        artworkAssetName: String? = nil,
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
        self.subtitle = subtitle
        self.directorCredit = directorCredit
        self.layoutTemplate = layoutTemplate
        self.genreStyle = genreStyle
        self.rarity = rarity
        self.artworkAssetName = artworkAssetName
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
        self.subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle) ?? ""
        self.directorCredit = try container.decodeIfPresent(String.self, forKey: .directorCredit) ?? ""
        self.layoutTemplate = try container.decodeIfPresent(PosterLayoutTemplate.self, forKey: .layoutTemplate) ?? .centeredMinimalOculus
        self.genreStyle = try container.decodeIfPresent(PosterGenreStyle.self, forKey: .genreStyle) ?? .kodakWarmDoc
        self.rarity = try container.decodeIfPresent(PosterRarity.self, forKey: .rarity) ?? .standard
        self.artworkAssetName = try container.decodeIfPresent(String.self, forKey: .artworkAssetName)
        self.focusMinutes = try container.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? 0
        self.blockedCount = try container.decodeIfPresent(Int.self, forKey: .blockedCount) ?? 0
        self.soberPercent = try container.decodeIfPresent(Int.self, forKey: .soberPercent) ?? 100
        self.isSeizedNG = try container.decodeIfPresent(Bool.self, forKey: .isSeizedNG) ?? false
        self.redeemedAt = try container.decodeIfPresent(Date.self, forKey: .redeemedAt)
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

    public init(
        dailiesCards: [DailiesCard] = [],
        posters: [CinemaPoster] = [],
        unlockedStyles: Set<String> = [
            PosterGenreStyle.kodakWarmDoc.rawValue,
            PosterGenreStyle.nordicMinimal.rawValue
        ],
        discoveredArtworks: Set<String> = []
    ) {
        self.dailiesCards = dailiesCards
        self.posters = posters
        self.unlockedStyles = unlockedStyles.union([
            PosterGenreStyle.kodakWarmDoc.rawValue,
            PosterGenreStyle.nordicMinimal.rawValue
        ])
        let posterAssets = Set(posters.filter { !$0.isSeizedNG }.compactMap(\.artworkAssetName))
        self.discoveredArtworks = discoveredArtworks.union(posterAssets)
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
    }
}
