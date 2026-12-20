import AppKit
import AVFoundation
import Combine
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Loads and caches lightweight thumbnails for image and video files inside the sandboxed extension.
final class ThumbnailLoader {
    static let shared = ThumbnailLoader()

    private let cache: NSCache<NSString, NSImage> = {
        let c = NSCache<NSString, NSImage>()
        c.countLimit = 250
        c.totalCostLimit = 30 * 1024 * 1024
        return c
    }()

    private init() {}

    static func isMediaPreviewable(url: URL) -> Bool {
        let ext = url.pathExtension
        guard !ext.isEmpty, let type = UTType(filenameExtension: ext) else {
            return false
        }
        return type.conforms(to: .image) || type.conforms(to: .movie) || type.conforms(to: .video)
    }

    func cachedThumbnail(for url: URL, pixelSize: Int) -> NSImage? {
        cache.object(forKey: cacheKey(for: url, pixelSize: pixelSize))
    }

    func loadThumbnail(for url: URL, pixelSize: Int) async -> NSImage? {
        let key = cacheKey(for: url, pixelSize: pixelSize)
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let ext = url.pathExtension
        guard !ext.isEmpty, let type = UTType(filenameExtension: ext) else {
            return nil
        }

        let image: NSImage?
        if type.conforms(to: .image) {
            image = await loadImageThumbnail(at: url, maxPixelSize: pixelSize)
        } else if type.conforms(to: .movie) || type.conforms(to: .video) {
            image = await loadVideoThumbnail(at: url, maxPixelSize: pixelSize)
        } else {
            image = nil
        }

        if let image, !Task.isCancelled {
            let cost = pixelSize * pixelSize * 4
            cache.setObject(image, forKey: key, cost: cost)
        }
        return image
    }

    func clearCache() {
        cache.removeAllObjects()
    }

    private func cacheKey(for url: URL, pixelSize: Int) -> NSString {
        "\(url.path)|\(pixelSize)" as NSString
    }

    private func loadImageThumbnail(at url: URL, maxPixelSize: Int) async -> NSImage? {
        await Task.detached(priority: .utility) {
            guard !Task.isCancelled else { return nil }
            let sourceOptions: [CFString: Any] = [
                kCGImageSourceShouldCache: false
            ]
            guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions as CFDictionary) else {
                return nil
            }
            let thumbOptions: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
            ]
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
                return nil
            }
            return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }.value
    }

    private func loadVideoThumbnail(at url: URL, maxPixelSize: Int) async -> NSImage? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxPixelSize, height: maxPixelSize)

        let targetTime = CMTime(seconds: 0.5, preferredTimescale: 600)
        if let result = try? await generator.image(at: targetTime) {
            let cgImage = result.image
            return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }
        if let fallback = try? await generator.image(at: .zero) {
            let cgImage = fallback.image
            return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }
        return nil
    }
}

@MainActor
private final class ThumbnailImageState: ObservableObject {
    @Published var image: NSImage?
}

/// Renders a real image/video thumbnail when applicable, falling back immediately to the native Finder file icon.
struct FileThumbnailView: View {
    let url: URL
    let size: CGFloat
    var cornerRadius: CGFloat = 4
    var isDimmed: Bool = false

    @StateObject private var state = ThumbnailImageState()

    private var targetPixelSize: Int {
        max(Int(size * 2), 64)
    }

    var body: some View {
        Group {
            if let thumbnail = state.image {
                Image(nsImage: thumbnail)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.primary.opacity(0.12), lineWidth: 0.5)
                    )
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: size, height: size)
            }
        }
        .opacity(isDimmed ? 0.7 : 1.0)
        .task(id: url) {
            guard ThumbnailLoader.isMediaPreviewable(url: url) else {
                state.image = nil
                return
            }
            if let cached = ThumbnailLoader.shared.cachedThumbnail(for: url, pixelSize: targetPixelSize) {
                state.image = cached
                return
            }
            state.image = nil
            let loaded = await ThumbnailLoader.shared.loadThumbnail(for: url, pixelSize: targetPixelSize)
            if !Task.isCancelled, let loaded {
                state.image = loaded
            }
        }
    }
}
