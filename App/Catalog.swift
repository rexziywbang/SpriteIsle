import Foundation
import ImageIO

struct SpriteFile: Equatable, Identifiable {
    let number: Int
    let url: URL
    var id: URL { url }

    var label: String {
        if url == Catalog.demo { return "Starter" }
        if url.deletingLastPathComponent() == Catalog.personal { return "Imported" }
        var path = url.deletingLastPathComponent().pathComponents
        if let start = path.lastIndex(of: "pokemon") {
            path = Array(path.dropFirst(start + 1))
        } else {
            path = Array(path.suffix(1))
        }
        var parts = path.filter { $0 != "versions" && $0 != "other" && !$0.hasPrefix("generation-") }
        let form = url.deletingPathExtension().lastPathComponent.dropFirst(String(number).count)
        if !form.isEmpty { parts.insert(String(form.drop(while: { $0 == "-" })), at: 0) }
        return parts.isEmpty ? "Default" : parts.joined(separator: " · ").replacingOccurrences(of: "-", with: " ").capitalized
    }

    var preference: Int {
        if url == Catalog.demo { return 50 }
        if url.deletingLastPathComponent() == Catalog.personal { return -1 }
        let path = url.pathComponents
        var rank = path.contains("showdown") ? 0 : path.contains("animated") ? 1 : url.pathExtension.lowercased() == "gif" ? 2 : 3
        if path.contains("back") { rank += 20 }
        if path.contains("shiny") { rank += 10 }
        if path.contains("female") { rank += 5 }
        if path.contains("icons") { rank += 4 }
        if path.contains("home") || path.contains("official-artwork") { rank += 3 }
        return rank
    }

    func clip() throws -> SpriteClip {
        guard try (url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= 8_388_608
        else { throw SpriteError.tooLarge }
        return try SpriteClip(data: Data(contentsOf: url, options: .mappedIfSafe))
    }

    func thumbnail() -> CGImage? {
        guard let image = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return Self.thumbnail(from: image)
    }

    static func thumbnail(from image: CGImageSource) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 96
        ]
        return CGImageSourceCreateThumbnailAtIndex(image, 0, options as CFDictionary)
    }
}

struct Catalog {
    static let demo = Bundle.main.url(forResource: "147", withExtension: "gif")!
    static let personal = URL.applicationSupportDirectory.appending(path: "MySprites", directoryHint: .isDirectory)
    static let names: [Int: String] = {
        guard let url = Bundle.main.url(forResource: "Names", withExtension: "csv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var names = [Int: String]()
        for line in text.split(whereSeparator: \.isNewline) {
            let pair = line.split(separator: ",")
            if pair.count == 2, let number = Int(pair[0]) {
                names[number] = pair[1].replacingOccurrences(of: "-", with: " ").capitalized
            }
        }
        return names
    }()

    private(set) var files = [Int: [SpriteFile]]()
    private(set) var numbers = [Int]()

    init() {
        files[147] = [SpriteFile(number: 147, url: Self.demo)]
        numbers = [147]
    }

    private(set) var allNumbers = SpriteLibrary.numbers.union([147]).sorted()

    func first(_ number: Int) -> SpriteFile? {
        files[number]?.first ?? SpriteLibrary.shared.first(number)
    }

    func versions(_ number: Int) -> [SpriteFile] {
        (files[number] ?? []) + SpriteLibrary.shared.versions(number)
    }

    static func fallbackFiles(for file: SpriteFile, in versions: [SpriteFile]) -> [SpriteFile] {
        // Some ride forms have WebP animations and an icon, but no standard PNG or GIF.
        // Keep one small, front-facing still in reach if the decoder rejects an animation.
        var choices = Array(versions.filter { $0 != file }.prefix(2))
        if let png = SpriteLibrary.shared.first(file.number, thumbnail: true),
           png != file, !choices.contains(png) {
            choices.append(png)
        }
        return choices
    }

    static func name(_ id: Int) -> String { names[id] ?? "Sprite \(id)" }

    func search(_ text: String, includeOnline: Bool) -> [Int] {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "#")))
        let ids = includeOnline ? allNumbers : numbers
        guard !query.isEmpty else { return ids }
        let digits = Int(query).map(String.init)
        return ids.filter { id in
            if let digits { return String(id).hasPrefix(digits) }
            return Self.name(id).localizedCaseInsensitiveContains(query.replacingOccurrences(of: "-", with: " "))
        }
    }

    // Scan names only. Decoding the full repository would consume gigabytes of memory.
    static func scan(folder: URL?, personal: URL = personal) throws -> Catalog {
        var catalog = Catalog()
        let manager = FileManager.default
        if let folder {
            let choices = ["sprites/pokemon", "pokemon"].map { folder.appending(path: $0, directoryHint: .isDirectory) }
            let root = choices.first { manager.fileExists(atPath: $0.path) } ?? folder
            guard let entries = manager.enumerator(at: root, includingPropertiesForKeys: [],
                                                   options: [.skipsHiddenFiles, .skipsPackageDescendants])
            else { throw SpriteError.unavailable }
            var found = false
            for case let url as URL in entries {
                try Task.checkCancellation()
                if catalog.add(url) { found = true }
            }
            guard found else { throw SpriteError.noSprites }
        }
        for url in (try? manager.contentsOfDirectory(at: personal, includingPropertiesForKeys: [])) ?? [] {
            _ = catalog.add(url)
        }
        catalog.numbers = catalog.files.keys.sorted()
        catalog.allNumbers = SpriteLibrary.numbers.union(catalog.numbers).sorted()
        for number in catalog.numbers {
            var ranked = catalog.files[number]!.map { ($0.preference, $0) }
            ranked.sort { lhs, rhs in lhs.0 == rhs.0 ? lhs.1.url.path < rhs.1.url.path : lhs.0 < rhs.0 }
            catalog.files[number] = ranked.map(\.1)
        }
        return catalog
    }

    private mutating func add(_ url: URL) -> Bool {
        guard ["png", "gif", "webp"].contains(url.pathExtension.lowercased()),
              let number = Int(url.deletingPathExtension().lastPathComponent), number > 0 else { return false }
        files[number, default: []].append(SpriteFile(number: number, url: url))
        return true
    }

    static func importFile(_ url: URL, number: Int) throws -> SpriteFile {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let original = SpriteFile(number: number, url: url)
        _ = try original.clip()
        try FileManager.default.createDirectory(at: personal, withIntermediateDirectories: true)
        let target = personal.appending(path: "\(number).\(url.pathExtension.lowercased())")
        try Data(contentsOf: url).write(to: target, options: .atomic)
        return SpriteFile(number: number, url: target)
    }

    mutating func insert(_ file: SpriteFile) {
        files[file.number, default: []].removeAll { $0.id == file.id }
        files[file.number, default: []].insert(file, at: 0)
        numbers = files.keys.sorted()
        allNumbers = SpriteLibrary.numbers.union(numbers).sorted()
    }
}
