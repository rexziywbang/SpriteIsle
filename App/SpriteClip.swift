import Foundation
import ImageIO
import UniformTypeIdentifiers

enum SpriteError: LocalizedError {
    case invalid, tooLarge, noSprites, unavailable

    var errorDescription: String? {
        switch self {
        case .invalid: "Choose a visible GIF, PNG or WebP sprite."
        case .tooLarge: "Choose a smaller sprite (up to 8 MB, 512 × 512 and 300 frames)."
        case .noSprites: "No numbered sprites found. Choose the sprites folder or one of its Pokémon folders."
        case .unavailable: "The source is unavailable. Choose the sprites folder again in Files."
        }
    }
}

struct SpriteClip {
    struct Frame {
        let image: CGImage
        let duration: Double
    }

    let frames: [Frame]

    init(data: Data) throws {
        guard data.count <= 8_388_608 else { throw SpriteError.tooLarge }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source) as String?,
              [UTType.gif, .png, .webP].contains(where: { $0.identifier == type }),
              let metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = metadata[kCGImagePropertyPixelWidth] as? Int,
              let height = metadata[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0 else { throw SpriteError.invalid }

        let count = CGImageSourceGetCount(source)
        guard count <= 300, width <= 512, height <= 512, count * width * height <= 12_000_000
        else { throw SpriteError.tooLarge }

        // Use one crop for every frame so transparent borders disappear without jitter.
        guard let mask = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                   bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                                   bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else {
            throw SpriteError.invalid
        }
        var decoded = [Frame]()
        for index in 0..<count {
            guard let image = CGImageSourceCreateImageAtIndex(source, index, nil),
                  image.width == width, image.height == height else { throw SpriteError.invalid }
            mask.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let delays = (properties?[kCGImagePropertyGIFDictionary]
                          ?? properties?[kCGImagePropertyPNGDictionary]
                          ?? properties?[kCGImagePropertyWebPDictionary]) as? [CFString: Any]
            let duration = (delays?["UnclampedDelayTime" as CFString] ?? delays?["DelayTime" as CFString]) as? Double ?? 0.1
            decoded.append(Frame(image: image, duration: duration < 0.011 ? 0.1 : min(duration, 10)))
        }
        guard let bytes = mask.data?.assumingMemoryBound(to: UInt8.self) else { throw SpriteError.invalid }
        var left = width, right = -1, top = height, bottom = -1
        for y in 0..<height {
            for x in 0..<width where bytes[y * width + x] > 0 {
                left = min(left, x)
                right = max(right, x)
                top = min(top, y)
                bottom = max(bottom, y)
            }
        }
        guard left <= right else { throw SpriteError.invalid }
        let crop = CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
        frames = decoded.map { Frame(image: $0.image.cropping(to: crop) ?? $0.image, duration: $0.duration) }
    }

    // Package small poses directly in ActivityKit's 4 KB payload. No App Group or network access.
    func islandPoses() throws -> [Data] {
        for limit in [36, 30, 24, 20, 16, 12] {
            var poses = [Data]()
            let samples = min(4, frames.count)
            for index in 0..<samples {
                let frame = frames[index * frames.count / samples].image
                let scale = min(1, Double(limit) / Double(max(frame.width, frame.height)))
                let width = max(1, Int((Double(frame.width) * scale).rounded()))
                let height = max(1, Int((Double(frame.height) * scale).rounded()))
                guard let bitmap = CGContext(data: nil, width: width, height: height,
                                             bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
                else { throw SpriteError.invalid }
                bitmap.interpolationQuality = .none
                bitmap.draw(frame, in: CGRect(x: 0, y: 0, width: width, height: height))
                let bytes = NSMutableData()
                guard let image = bitmap.makeImage(),
                      let dest = CGImageDestinationCreateWithData(bytes, UTType.png.identifier as CFString, 1, nil)
                else { throw SpriteError.invalid }
                CGImageDestinationAddImage(dest, image, nil)
                guard CGImageDestinationFinalize(dest) else { throw SpriteError.invalid }
                if !poses.contains(bytes as Data) { poses.append(bytes as Data) }
            }
            while !poses.isEmpty {
                if try JSONEncoder().encode(poses).count <= 3450 {
                    if poses.count > 1 || frames.count == 1 || limit == 12 { return poses }
                    break
                }
                poses.removeLast()
            }
        }
        throw SpriteError.tooLarge
    }
}
