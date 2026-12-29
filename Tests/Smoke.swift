import Foundation
import ImageIO
import UniformTypeIdentifiers

// Standalone check for the actual decoder, activity payload and folder index.
@main
struct Smoke {
    static func main() throws {
        let gif = try Data(contentsOf: Catalog.demo)
        let clip = try SpriteClip(data: gif)
        precondition(clip.frames.count == 20 && clip.frames[0].duration == 0.1)
        precondition(clip.frames.allSatisfy { $0.image.width == 30 && $0.image.height == 36 })
        precondition((try? SpriteClip(data: Data([1, 2, 3]))) == nil)
        precondition((try? SpriteClip(data: Data(count: 8_388_609))) == nil)

        let animated = NSMutableData()
        let writer = CGImageDestinationCreateWithData(animated, UTType.png.identifier as CFString, 2, nil)!
        CGImageDestinationSetProperties(writer, [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGLoopCount: 0]] as CFDictionary)
        for index in [0, 5] {
            let properties = [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGDelayTime: 0.12]]
            CGImageDestinationAddImage(writer, clip.frames[index].image, properties as CFDictionary)
        }
        precondition(CGImageDestinationFinalize(writer))
        let apng = try SpriteClip(data: animated as Data)
        precondition(apng.frames.count == 2 && abs(apng.frames[0].duration - 0.12) < 0.001)
        // Solid purple 2 × 2 lossless WebP.
        let webp = Data(base64Encoded: "UklGRh4AAABXRUJQVlA4TBEAAAAvAUAAAAdQm151s/+BiOh/AAA=")!
        let still = try SpriteClip(data: webp)
        precondition(still.frames.count == 1 && still.frames[0].image.width == 2)

        var state = IslandState(number: 147, poses: try clip.islandPoses())
        precondition(state.poses.count > 1 && state.label == "NO. 147")
        state.beat += 1
        precondition(state.pose == 1)
        let payload = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(IslandState.self, from: payload)
        precondition(decoded == state && payload.count < 4096)

        let fresh = Catalog()
        let online = SpriteLibrary.shared
        precondition(fresh.numbers == [147] && fresh.allNumbers.count >= 1351)
        precondition(Set(Catalog.names.keys).isSubset(of: SpriteLibrary.numbers))
        precondition(fresh.allNumbers.allSatisfy { fresh.first($0)?.number == $0 })
        precondition(fresh.search("pikachu", includeOnline: true).first == 25)
        precondition(fresh.search("pikachu", includeOnline: false).isEmpty)
        precondition(fresh.first(147)?.url == Catalog.demo)
        precondition(fresh.versions(201).contains { $0.url.lastPathComponent == "201-b.png" })
        precondition(fresh.versions(25).contains { $0.url.pathComponents.contains("shiny") })
        precondition(fresh.first(10264)?.url.pathExtension == "webp")
        for id in SpriteLibrary.numbers {
            let thumbnail = online.first(id, thumbnail: true)!
            precondition(thumbnail.url.lastPathComponent == "\(id).png")
            let first = fresh.first(id)!
            let options = [first] + Catalog.fallbackFiles(for: first, in: fresh.versions(id))
            precondition(options.contains(thumbnail))
        }
        for id in 1...1025 {
            let file = online.first(id)!
            precondition(file.url.host == "raw.githubusercontent.com")
            precondition(file.url.lastPathComponent == "\(id).gif")
            precondition(online.first(id, thumbnail: true)?.url.lastPathComponent == "\(id).png")
        }
        print("Indexed \(fresh.allNumbers.count) IDs. All 1,025 species have GIF choices and PNG thumbnails.")

        let manager = FileManager.default
        let base = manager.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? manager.removeItem(at: base) }
        let fixtures = [
            "sprites/pokemon/other/showdown/147.gif": gif,
            "sprites/pokemon/other/showdown/shiny/147.gif": gif,
            "sprites/pokemon/versions/generation-v/black-white/animated/25.png": animated as Data,
            "sprites/pokemon/versions/generation-ix/scarlet-violet/1025.webp": webp,
            "sprites/pokemon/10001.png": state.poses[0],
            "sprites/pokemon/60000.gif": gif,
            "sprites/items/90.png": state.poses[0]
        ]
        for (name, bytes) in fixtures {
            let url = base.appending(path: name)
            try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try bytes.write(to: url)
        }
        for dir in [base, base.appending(path: "sprites"), base.appending(path: "sprites/pokemon")] {
            let catalog = try Catalog.scan(folder: dir, personal: base.appending(path: "empty"))
            precondition(catalog.numbers == [25, 147, 1025, 10001, 60000])
            precondition(catalog.files[147]?.first?.label == "Showdown")
            precondition(catalog.files[147]!.contains { $0.label.contains("Shiny") })
            precondition(catalog.search("#0147", includeOnline: false) == [147])
            precondition(catalog.search("DrAtiNi", includeOnline: false) == [147])
            precondition(catalog.search("Bulbasaur", includeOnline: true).first == 1)
            for value in catalog.numbers {
                let file = catalog.files[value]!.first!
                precondition(file.thumbnail() != nil)
                _ = try file.clip()
            }
        }
        print("Passed GIF, APNG, PNG, WebP, catalog and \(payload.count)-byte Live Activity payload checks.")
    }
}
