// Modified for Cirrus. WebKit-only macOS fork.
import AppKit
import ImageIO
import MediaPlayer

/// System artwork retains the source pixels. Accent's 112px thumbnail is
/// deliberately only for the small in-app player and its color analysis.
enum NowPlayingArtwork {

    static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let width = properties[kCGImagePropertyPixelWidth as String] as? NSNumber,
              let height = properties[kCGImagePropertyPixelHeight as String] as? NSNumber,
              width.intValue > 0, height.intValue > 0 else { return nil }
        // ImageIO's transform applies EXIF orientation. The limit is the
        // source's own maximum side, so this retains every original pixel.
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(width.intValue, height.intValue),
        ] as CFDictionary)
    }

    @MainActor static func item(_ image: CGImage) -> MPMediaItemArtwork {
        let size = NSSize(width: image.width, height: image.height)
        let original = NSImage(cgImage: image, size: size)
        return MPMediaItemArtwork(boundsSize: size) { _ in original }
    }

    @MainActor private static var known: [URL: CGImage] = [:]
    @MainActor private static var waiting: [URL: [(CGImage?) -> Void]] = [:]

    @MainActor static func load(_ url: URL, then: @escaping (CGImage?) -> Void) {
        if let image = known[url] { then(image); return }
        if waiting[url] != nil { waiting[url]?.append(then); return }
        waiting[url] = [then]
        var request = URLRequest(url: url, timeoutInterval: 8)
        request.setValue("image/*", forHTTPHeaderField: "Accept")
        URLSession.shared.dataTask(with: request) { data, _, _ in
            let image = data.flatMap(decode)
            DispatchQueue.main.async {
                if let image {
                    if known.count >= 4 { known.removeAll() }
                    known[url] = image
                }
                let callbacks = waiting.removeValue(forKey: url) ?? []
                callbacks.forEach { $0(image) }
            }
        }.resume()
    }
}
