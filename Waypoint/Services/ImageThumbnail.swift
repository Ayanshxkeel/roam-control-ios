import Foundation
import ImageIO

/// Decode a bounded thumbnail without allocating the full uploaded photograph.
enum ImageThumbnail {
    static func make(_ data: Data, maximum: Int = 128) -> CGImage? {
        guard !data.isEmpty, data.count <= 25_000_000, (1...512).contains(maximum),
              let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? NSNumber,
              let height = properties[kCGImagePropertyPixelHeight] as? NSNumber,
              width.doubleValue > 0, height.doubleValue > 0,
              width.doubleValue <= 20000, height.doubleValue <= 20000,
              width.doubleValue * height.doubleValue <= 100_000_000 else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximum,
            kCGImageSourceShouldCacheImmediately: true
        ] as CFDictionary)
    }
}
