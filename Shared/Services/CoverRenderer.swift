import CoreGraphics
import Foundation
import PDFKit

/// First-page covers for PDFs, cached outside the library because they can always be drawn again.
actor CoverRenderer {
    static let shared = CoverRenderer()
    private let cache = NSCache<NSUUID, CGImage>()
    private let folder = URL.cachesDirectory.appending(path: "Covers", directoryHint: .isDirectory)

    func cover(for id: UUID, original: URL) -> CGImage? {
        if let image = cache.object(forKey: id as NSUUID) { return image }
        let file = folder.appending(path: "\(id.uuidString).png")
        if let source = CGImageSourceCreateWithURL(file as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            cache.setObject(image, forKey: id as NSUUID)
            return image
        }
        // Opening an evicted file would download the whole PDF just for a thumbnail.
        let status = try? original.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]).ubiquitousItemDownloadingStatus
        guard status != .notDownloaded, let image = Self.render(original) else { return nil }
        cache.setObject(image, forKey: id as NSUUID)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let destination = CGImageDestinationCreateWithURL(file as CFURL, "public.png" as CFString, 1, nil) {
            CGImageDestinationAddImage(destination, image, nil)
            CGImageDestinationFinalize(destination)
        }
        return image
    }

    private static func render(_ url: URL) -> CGImage? {
        guard let page = PDFDocument(url: url)?.page(at: 0) else { return nil }
        let bounds = page.bounds(for: .cropBox)
        let isTurned = page.rotation % 180 != 0
        let size = isTurned ? CGSize(width: bounds.height, height: bounds.width) : bounds.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(600 / size.width, 900 / size.height)
        guard let context = CGContext(
            data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: context.width, height: context.height))
        context.scaleBy(x: scale, y: scale)
        page.draw(with: .cropBox, to: context)
        return context.makeImage()
    }
}
