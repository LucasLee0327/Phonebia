import Foundation
import Observation
import UIKit

public struct RemotePosterManifest: Codable, Sendable {
    public let schemaVersion: Int
    public let version: String
    public let generatedAt: String?
    public let baseImageURL: String
    public let themes: [PosterThemeDefinition]
    public let artworks: [RemotePosterArtworkDTO]
}

public struct RemotePosterArtworkDTO: Codable, Sendable {
    public let id: String
    public let catalogNumber: Int
    public let season: Int
    public let themeID: String
    public let minRarity: PosterRarity
    public let moodTitle: String
    public let poeticTitleZH: String?
    public let poeticTitleEN: String?
    public let fileName: String
    public let topScrim: Double?
    public let bottomScrim: Double?
    public let isLightTop: Bool?
}

@MainActor
@Observable
public final class RemotePosterAtlasService {
    public static let shared = RemotePosterAtlasService()
    public static let defaultManifestURLString = "https://raw.githubusercontent.com/LucasLee0327/Phonebia-posters/main/manifest.json"

    public private(set) var remoteManifest: RemotePosterManifest?
    public private(set) var lastSyncedAt: Date?
    public private(set) var isSyncing: Bool = false
    public private(set) var lastSyncError: String?

    private let session: URLSession
    private var lastAttemptAt: Date?

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 25
        self.session = URLSession(configuration: config)
        loadCachedManifestFromDisk()
    }

    public var mergedThemes: [PosterThemeDefinition] {
        if let remoteThemes = remoteManifest?.themes, !remoteThemes.isEmpty {
            return remoteThemes
        }
        return PosterThemeDefinition.builtInThemes
    }

    public var mergedCatalogEntries: [PosterArtworkEntry] {
        let bundled = PosterArtworkCatalog.allEntries
        guard let manifest = remoteManifest else {
            return bundled
        }

        let base = manifest.baseImageURL
        var byID: [String: PosterArtworkEntry] = [:]
        for item in bundled {
            byID[item.assetName] = item
        }

        var ordered: [PosterArtworkEntry] = []
        var seen: Set<String> = []

        for dto in manifest.artworks {
            let fullURL = base.hasSuffix("/") ? "\(base)\(dto.fileName)" : "\(base)/\(dto.fileName)"
            let fallbackGenre = PosterGenreStyle.fromThemeID(dto.themeID)
            let existing = byID[dto.id]
            let merged = PosterArtworkEntry(
                catalogNumber: dto.catalogNumber,
                assetName: dto.id,
                genres: existing?.genres ?? [fallbackGenre],
                themeID: dto.themeID,
                minRarity: dto.minRarity,
                moodTitle: dto.moodTitle,
                dropArchetype: existing?.dropArchetype ?? .dailyStandard,
                conditionHint: existing?.conditionHint ?? "\(PosterThemeDefinition.resolved(forThemeID: dto.themeID, in: mergedThemes).displayName)｜\(dto.minRarity.displayName)抽池",
                poeticTitleZH: dto.poeticTitleZH,
                poeticTitleEN: dto.poeticTitleEN,
                remoteURLString: fullURL,
                topScrim: dto.topScrim ?? existing?.topScrim ?? 0.42,
                bottomScrim: dto.bottomScrim ?? existing?.bottomScrim ?? 0.56,
                isLightTop: dto.isLightTop ?? existing?.isLightTop ?? false,
                season: dto.season
            )
            ordered.append(merged)
            seen.insert(dto.id)
        }

        for item in bundled where !seen.contains(item.assetName) {
            ordered.append(item)
        }
        return ordered.sorted { $0.catalogNumber < $1.catalogNumber }
    }

    public func refreshManifestIfNeeded(force: Bool = false) async {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil && !force {
            return
        }
        if isSyncing { return }
        let now = Date()
        if !force, let last = lastAttemptAt, now.timeIntervalSince(last) < 6 * 3600 {
            return
        }
        lastAttemptAt = now
        isSyncing = true
        defer { isSyncing = false }

        guard let url = URL(string: Self.defaultManifestURLString) else { return }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                lastSyncError = "遠端圖庫暫時無回應"
                return
            }
            let decoded = try Self.decodeManifest(from: data)
            self.remoteManifest = decoded
            self.lastSyncedAt = now
            self.lastSyncError = nil
            saveManifestDataToDisk(data)
        } catch {
            lastSyncError = error.localizedDescription
        }
    }

    public nonisolated static func decodeManifest(from data: Data) throws -> RemotePosterManifest {
        try JSONDecoder().decode(RemotePosterManifest.self, from: data)
    }

    public nonisolated func loadUIImage(for assetName: String) -> UIImage? {
        if let bundled = UIImage(named: assetName) {
            return bundled
        }
        let diskURL = Self.cachedImageFileURL(for: assetName)
        if FileManager.default.fileExists(atPath: diskURL.path),
           let data = try? Data(contentsOf: diskURL),
           let img = UIImage(data: data) {
            return img
        }
        return nil
    }

    @discardableResult
    public func ensureImageDownloaded(for entry: PosterArtworkEntry) async -> UIImage? {
        if let local = loadUIImage(for: entry.assetName) {
            return local
        }
        guard let urlString = entry.remoteURLString, let url = URL(string: urlString) else {
            return nil
        }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let image = UIImage(data: data) else {
                return nil
            }
            let fileURL = Self.cachedImageFileURL(for: entry.assetName)
            let dir = fileURL.deletingLastPathComponent()
            if !FileManager.default.fileExists(atPath: dir.path) {
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            try? data.write(to: fileURL, options: .atomic)
            return image
        } catch {
            return nil
        }
    }

    // MARK: - Disk Cache Helpers

    private nonisolated static func cacheDirectoryURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Phonebia/PosterAtlas", isDirectory: true)
    }

    private nonisolated static func cachedManifestFileURL() -> URL {
        cacheDirectoryURL().appendingPathComponent("manifest_cache.json")
    }

    private nonisolated static func cachedImageFileURL(for assetName: String) -> URL {
        let safeName = assetName.replacingOccurrences(of: "/", with: "_")
        return cacheDirectoryURL()
            .appendingPathComponent("images", isDirectory: true)
            .appendingPathComponent("\(safeName).jpg")
    }

    private func loadCachedManifestFromDisk() {
        let url = Self.cachedManifestFileURL()
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decoded = try? Self.decodeManifest(from: data) else {
            return
        }
        self.remoteManifest = decoded
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let modified = attrs[.modificationDate] as? Date {
            self.lastSyncedAt = modified
        }
    }

    private func saveManifestDataToDisk(_ data: Data) {
        let url = Self.cachedManifestFileURL()
        let dir = url.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try? data.write(to: url, options: .atomic)
    }
}
