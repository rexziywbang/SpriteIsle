import Foundation
import Observation

@MainActor @Observable
final class Player {
    private(set) var catalog = Catalog()
    private(set) var selected = SpriteFile(number: 147, url: Catalog.demo)
    private(set) var clip: SpriteClip?
    private(set) var busy = false
    private(set) var linkedFolder: URL?
    private var restored = false
    private let defaults = UserDefaults.standard
    private let session = IslandSession()
    private var liveSource: String? { defaults.string(forKey: "liveSource") }
    var problem: String?

    var live: IslandState? { session.current }
    var isLive: Bool { live?.number == selected.number && selected.url.path == liveSource }
    private(set) var variants: [SpriteFile] = []

    init() {
        clip = try? selected.clip()
        variants = catalog.versions(147)
    }

    func restore() async {
        session.refresh()
        guard !restored else { return }
        restored = true
        var restoredFolder: URL?
        if let bookmark = defaults.data(forKey: "sourceFolder") {
            var stale = false
            restoredFolder = try? URL(resolvingBookmarkData: bookmark, options: [.withoutUI],
                                      relativeTo: nil, bookmarkDataIsStale: &stale)
            if restoredFolder == nil { problem = SpriteError.unavailable.localizedDescription }
        }
        await link(restoredFolder, restoring: true)
        if restoredFolder != nil && linkedFolder == nil { await link(nil, restoring: true) }
    }

    func refresh() { session.refresh() }

    func link(_ folder: URL?, restoring: Bool = false) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        let scoped = folder?.startAccessingSecurityScopedResource() ?? false
        do {
            let listing = try await Task.detached(priority: .userInitiated) {
                try Catalog.scan(folder: folder)
            }.value
            let bookmark = try folder?.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
            linkedFolder?.stopAccessingSecurityScopedResource()
            linkedFolder = folder
            if folder != nil || !restoring {
                defaults.set(bookmark, forKey: "sourceFolder")
            }
            catalog = listing
            let number = defaults.integer(forKey: "selectedNumber")
            let last = defaults.string(forKey: "selectedPath")
            let options = listing.versions(listing.first(number) == nil ? 147 : number)
            let choice = restoring ? options.first { $0.url.path == last } : nil
            await load(choice ?? options[0], allowFallback: true)
        } catch {
            if scoped { folder?.stopAccessingSecurityScopedResource() }
            problem = error.localizedDescription
        }
    }

    func select(_ file: SpriteFile, allowFallback: Bool = false) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        await load(file, allowFallback: allowFallback)
    }

    private func load(_ file: SpriteFile, allowFallback: Bool = false) async {
        let versions = catalog.versions(file.number)
        let alternatives = allowFallback ? Array(versions.filter { $0 != file }.prefix(3)) : []
        do {
            let (source, decoded) = try await Task.detached(priority: .userInitiated) {
                do {
                    return (file, try await file.loadClip())
                } catch {
                    // Skip broken or oversized files, without retrying an offline host.
                    if let network = error as? URLError, network.code != .badServerResponse {
                        throw network
                    }
                    for alternate in alternatives {
                        if let clip = try? await alternate.loadClip() { return (alternate, clip) }
                    }
                    throw error
                }
            }.value
            variants = versions
            selected = source
            clip = decoded
            defaults.set(source.number, forKey: "selectedNumber")
            defaults.set(source.url.path, forKey: "selectedPath")
        } catch {
            problem = file.url.isFileURL ? error.localizedDescription :
                "Couldn’t open \(Catalog.name(file.number)) from GitHub. Check your connection or choose On device in Browse Pokémon."
        }
    }

    func step(_ amount: Int) async {
        let numbers = catalog.allNumbers
        guard let index = numbers.firstIndex(of: selected.number), numbers.count > 1 else { return }
        let target = numbers[(index + amount + numbers.count) % numbers.count]
        if let file = catalog.first(target) { await select(file, allowFallback: true) }
    }

    func add(_ urls: [URL], as number: Int?) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        var first: SpriteFile?
        var failures = [String]()
        for url in urls {
            guard let id = number ?? Int(url.deletingPathExtension().lastPathComponent), id > 0 else {
                failures.append(url.lastPathComponent)
                continue
            }
            do {
                let file = try await Task.detached(priority: .userInitiated) {
                    try Catalog.importFile(url, number: id)
                }.value
                catalog.insert(file)
                if liveSource == file.url.path { defaults.removeObject(forKey: "liveSource") }
                if first == nil { first = file }
            } catch {
                failures.append(url.lastPathComponent)
            }
        }
        if let first { await load(first) }
        if let failed = failures.first {
            problem = "Couldn’t import \(failed). Choose numbered files like 147.gif, or pick a name in All first."
        }
    }

    func toggle() async {
        guard !busy, let clip else { return }
        busy = true
        defer { busy = false }
        do {
            if isLive {
                await session.stop()
                defaults.removeObject(forKey: "liveSource")
            } else {
                let poses = try await Task.detached(priority: .userInitiated) { try clip.islandPoses() }.value
                try await session.show(IslandState(number: selected.number, poses: poses))
                defaults.set(selected.url.path, forKey: "liveSource")
            }
        } catch {
            problem = error.localizedDescription
        }
    }

    func end() async {
        await session.stop()
        defaults.removeObject(forKey: "liveSource")
    }
}
