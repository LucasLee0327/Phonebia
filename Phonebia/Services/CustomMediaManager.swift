import Foundation
import ImageIO
import UIKit

@MainActor
public enum CustomMediaManager {
    public static func customMediaDirectory() -> URL {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        let dir = appSupport
            .appendingPathComponent("Phonebia", isDirectory: true)
            .appendingPathComponent("CustomMedia", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func fileURL(for item: CustomMediaItem) -> URL {
        customMediaDirectory().appendingPathComponent(item.fileName)
    }

    public static func deleteFile(for item: CustomMediaItem) {
        try? FileManager.default.removeItem(at: fileURL(for: item))
    }

    public static func saveMediaData(
        _ data: Data,
        suggestedName: String,
        fileExtension: String? = nil
    ) throws -> CustomMediaItem {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else {
            throw NSError(
                domain: "CustomMediaManager",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "無法辨識的圖片或 GIF 格式"]
            )
        }

        let isGIF = isGIFData(data)
        let ext: String
        if isGIF {
            ext = "gif"
        } else if let fileExtension, !fileExtension.isEmpty {
            ext = fileExtension.lowercased()
        } else {
            ext = "jpg"
        }

        let fileName = "media_\(UUID().uuidString).\(ext)"
        let destination = customMediaDirectory().appendingPathComponent(fileName)
        try data.write(to: destination, options: [.atomic])

        let cleanName = suggestedName.trimmingCharacters(in: .whitespacesAndNewlines)
        return CustomMediaItem(
            name: cleanName.isEmpty ? (isGIF ? "自訂動態 GIF" : "自訂提醒圖片") : cleanName,
            fileName: fileName,
            isGIF: isGIF
        )
    }

    public static func importMediaFile(from securityScopedURL: URL) throws -> CustomMediaItem {
        let accessed = securityScopedURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                securityScopedURL.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: securityScopedURL)
        let baseName = securityScopedURL.deletingPathExtension().lastPathComponent
        return try saveMediaData(
            data,
            suggestedName: baseName,
            fileExtension: securityScopedURL.pathExtension
        )
    }

    public static func loadAnimatedUIImage(for item: CustomMediaItem) -> UIImage? {
        let url = fileURL(for: item)
        guard let data = try? Data(contentsOf: url) else { return nil }

        if !item.isGIF {
            return UIImage(data: data)
        }

        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }
        let count = CGImageSourceGetCount(source)
        if count <= 1 {
            return UIImage(data: data)
        }

        var frames: [UIImage] = []
        var totalDuration: Double = 0.0
        frames.reserveCapacity(count)

        for idx in 0..<count {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, idx, nil) else { continue }
            let frameDuration = gifFrameDuration(source: source, index: idx)
            totalDuration += frameDuration
            frames.append(UIImage(cgImage: cgImage))
        }

        guard !frames.isEmpty else { return UIImage(data: data) }
        return UIImage.animatedImage(with: frames, duration: max(0.2, totalDuration))
    }

    private static func isGIFData(_ data: Data) -> Bool {
        guard data.count >= 6 else { return false }
        let header = String(data: data.prefix(6), encoding: .ascii) ?? ""
        return header == "GIF87a" || header == "GIF89a"
    }

    private static func gifFrameDuration(source: CGImageSource, index: Int) -> Double {
        guard let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
              let gifDict = props[kCGImagePropertyGIFDictionary] as? [CFString: Any] else {
            return 0.1
        }
        if let unclamped = gifDict[kCGImagePropertyGIFUnclampedDelayTime] as? Double, unclamped > 0.01 {
            return unclamped
        }
        if let delay = gifDict[kCGImagePropertyGIFDelayTime] as? Double, delay > 0.01 {
            return delay
        }
        return 0.1
    }
}
