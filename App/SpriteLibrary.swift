import Foundation
import ImageIO

/// A single pinned snapshot of numbered paths. Images stay at their original source.
struct SpriteLibrary: Decodable {
    let revision: String
    let templates: [String]
    let entries: [String: [Int]]

    static let shared: SpriteLibrary = {
        if let url = Bundle.main.url(forResource: "RemoteIndex", withExtension: "json"),
           let bytes = try? Data(contentsOf: url),
           let library = try? JSONDecoder().decode(SpriteLibrary.self, from: bytes) {
            return library
        }
        return SpriteLibrary(revision: "", templates: [], entries: [:])
    }()
    static let numbers = Set(shared.entries.keys.compactMap(Int.init))

    private func file(_ number: Int, template: Int) -> SpriteFile {
        let base = URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/\(revision)/sprites/pokemon/")!
        let path = templates[template].replacingOccurrences(of: "#", with: String(number))
        return SpriteFile(number: number, url: base.appending(path: path, directoryHint: .notDirectory))
    }

    func first(_ number: Int, thumbnail: Bool = false) -> SpriteFile? {
        guard let options = entries[String(number)], let first = options.first else { return nil }
        if thumbnail {
            let png = options.first { templates[$0] == "#.png" }
                ?? options.first { templates[$0].hasSuffix("/icons/#.png") }
            if let png { return file(number, template: png) }
        }
        return file(number, template: first)
    }

    func versions(_ number: Int) -> [SpriteFile] {
        (entries[String(number)] ?? []).map { file(number, template: $0) }
    }
}

extension SpriteFile {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.httpMaximumConnectionsPerHost = 5
        config.urlCache = URLCache(memoryCapacity: 16 * 1024 * 1024, diskCapacity: 0)
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 24
        return URLSession(configuration: config)
    }()

    private func onlineData(canRetry: Bool = true) async throws -> Data {
        try Task.checkCancellation()
        guard url.scheme == "https", url.host == "raw.githubusercontent.com" else {
            throw URLError(.badURL)
        }
        let (data, response) = try await Self.session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 429 || http.statusCode == 503 {
            let delay = http.value(forHTTPHeaderField: "Retry-After").map { Int($0) ?? 60 } ?? 2
            guard canRetry && delay <= 10 else { throw URLError(.resourceUnavailable) }
            try await Task.sleep(for: .seconds(max(1, delay)))
            return try await onlineData(canRetry: false)
        }
        guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
        guard data.count <= 8_388_608 else { throw SpriteError.tooLarge }
        return data
    }

    func loadClip() async throws -> SpriteClip {
        if url.isFileURL { return try clip() }
        return try await SpriteClip(data: onlineData())
    }

    func loadThumbnail() async -> CGImage? {
        if url.isFileURL { return thumbnail() }
        // Avoid starting new transfers for tiles that immediately scroll offscreen.
        do { try await Task.sleep(for: .milliseconds(150)) } catch { return nil }
        let small = SpriteLibrary.shared.first(number, thumbnail: true) ?? self
        guard let bytes = try? await small.onlineData(),
              let source = CGImageSourceCreateWithData(bytes as CFData, nil) else { return nil }
        return Self.thumbnail(from: source)
    }
}
