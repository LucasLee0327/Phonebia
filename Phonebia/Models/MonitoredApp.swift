import Foundation

public enum StrictnessLevel: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case standard = "standard"
    case strict = "strict"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: return "標準攔截"
        case .strict: return "極嚴格"
        }
    }

    public var description: String {
        switch self {
        case .standard: return "依排程封鎖，支援已設定之無聲緊急通道"
        case .strict: return "觸發時強制最高摩擦驗證且縮短緊急通行上限"
        }
    }
}

public struct MonitoredApp: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var urlScheme: String
    public var symbolName: String
    public var accentHex: String
    public var isEnabled: Bool
    public var strictness: StrictnessLevel
    public var shortcutConfigured: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        urlScheme: String = "",
        symbolName: String = "app.badge.fill",
        accentHex: String = "#FF3B1D",
        isEnabled: Bool = true,
        strictness: StrictnessLevel = .standard,
        shortcutConfigured: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.urlScheme = urlScheme
        self.symbolName = symbolName
        self.accentHex = accentHex
        self.isEnabled = isEnabled
        self.strictness = strictness
        self.shortcutConfigured = shortcutConfigured
        self.createdAt = createdAt
    }

    public var launchURL: URL? {
        let trimmed = urlScheme.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized = trimmed.contains("://") ? trimmed : "\(trimmed)://"
        return URL(string: normalized)
    }
}

public struct MonitoredAppPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let urlScheme: String
    public let symbolName: String
    public let accentHex: String
    public let category: String

    public func toMonitoredApp(strictness: StrictnessLevel = .standard) -> MonitoredApp {
        MonitoredApp(
            name: name,
            urlScheme: urlScheme,
            symbolName: symbolName,
            accentHex: accentHex,
            isEnabled: true,
            strictness: strictness,
            shortcutConfigured: false
        )
    }

    public static let catalog: [MonitoredAppPreset] = [
        MonitoredAppPreset(id: "facebook", name: "Facebook", urlScheme: "fb://", symbolName: "person.2.wave.2.fill", accentHex: "#1877F2", category: "社群媒體"),
        MonitoredAppPreset(id: "instagram", name: "Instagram", urlScheme: "instagram://", symbolName: "camera.aperture", accentHex: "#E4405F", category: "社群媒體"),
        MonitoredAppPreset(id: "threads", name: "Threads", urlScheme: "barcelona://", symbolName: "at.circle.fill", accentHex: "#A8ACB8", category: "社群媒體"),
        MonitoredAppPreset(id: "youtube", name: "YouTube", urlScheme: "youtube://", symbolName: "play.rectangle.fill", accentHex: "#FF0033", category: "影音娛樂"),
        MonitoredAppPreset(id: "tiktok", name: "TikTok", urlScheme: "snssdk1233://", symbolName: "waveform.path.ecg", accentHex: "#00E5D4", category: "短影音"),
        MonitoredAppPreset(id: "x", name: "X (Twitter)", urlScheme: "twitter://", symbolName: "xmark.circle.fill", accentHex: "#9BA3B4", category: "社群媒體"),
        MonitoredAppPreset(id: "line", name: "LINE", urlScheme: "line://", symbolName: "bubble.left.and.bubble.right.fill", accentHex: "#06C755", category: "即時通訊"),
        MonitoredAppPreset(id: "dcard", name: "Dcard", urlScheme: "dcard://", symbolName: "flame.fill", accentHex: "#006AA6", category: "論壇"),
        MonitoredAppPreset(id: "reddit", name: "Reddit", urlScheme: "reddit://", symbolName: "globe.americas.fill", accentHex: "#FF4500", category: "論壇"),
        MonitoredAppPreset(id: "shortcuts", name: "捷徑", urlScheme: "shortcuts://", symbolName: "square.stack.3d.up.fill", accentHex: "#FF6B35", category: "防偷關自動化")
    ]
}
