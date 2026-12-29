import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    let player: Player
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var showAll = true
    @State private var importFolder = false
    @State private var importSprites = false
    @State private var importNumber: Int?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    Button {
                        importFolder = true
                    } label: {
                        Label(player.linkedFolder == nil ? "Add folder" : "Change folder", systemImage: "folder.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button {
                        importNumber = nil
                        importSprites = true
                    } label: {
                        Label("Add files", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .disabled(player.busy)
                if player.busy {
                    ProgressView("Loading sprites…")
                } else if let url = player.linkedFolder {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text(url.lastPathComponent).lineLimit(1)
                        Spacer()
                        Button("Rescan") { Task { await player.link(url) } }
                        Button("Unlink") { Task { await player.link(nil) } }
                    }
                    .font(.footnote)
                } else {
                    Text("Tap any Pokémon to load its sprite from GitHub. Add your own files for offline use.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Picker("Filter", selection: $showAll) {
                    Text("All (\(player.catalog.allNumbers.count))").tag(true)
                    Text("On device (\(player.catalog.numbers.count))").tag(false)
                }
                .pickerStyle(.segmented)
                let numbers = player.catalog.search(query, includeOnline: showAll)
                if numbers.isEmpty {
                    ContentUnavailableView {
                        Label("No sprites found", systemImage: "magnifyingglass")
                    } description: {
                        Text("Search by name or number, or switch to All to browse online.")
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                            ForEach(numbers, id: \.self) { number in
                                let file = player.catalog.first(number)
                                Button {
                                    if let file {
                                        Task {
                                            await player.select(file, allowFallback: true)
                                            if player.problem == nil { dismiss() }
                                        }
                                    } else {
                                        importNumber = number
                                        importSprites = true
                                    }
                                } label: {
                                    LibraryTile(number: number, file: file, current: player.selected.number == number)
                                }
                                .contextMenu {
                                    Button("Add my own file") {
                                        importNumber = number
                                        importSprites = true
                                    }
                                }
                                .buttonStyle(.plain)
                                .disabled(player.busy)
                                .accessibilityLabel("\(file == nil ? "Add" : "Choose") \(Catalog.name(number)), number \(number)")
                                .accessibilityIdentifier("sprite-\(number)")
                            }
                        }
                        .padding(.vertical, 3)
                    }
                    .scrollDismissesKeyboard(.immediately)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .navigationTitle("Pokémon")
            .searchable(text: $query, prompt: "Name or number")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .tint(.actionBlue)
            .fileImporter(isPresented: $importFolder, allowedContentTypes: [.folder]) { result in
                switch result {
                case .success(let url):
                    Task {
                        await player.link(url)
                        if player.problem == nil {
                            query = ""
                            showAll = false
                        }
                    }
                case .failure(let error): player.problem = error.localizedDescription
                }
            }
            .fileImporter(isPresented: $importSprites, allowedContentTypes: [.gif, .png, .webP],
                          allowsMultipleSelection: importNumber == nil) { result in
                switch result {
                case .success(let urls):
                    Task {
                        await player.add(urls, as: importNumber)
                        if player.problem == nil { dismiss() }
                    }
                case .failure(let error): player.problem = error.localizedDescription
                }
            }
            .alert("Sprite library", isPresented: Binding(
                get: { player.problem != nil }, set: { if !$0 { player.problem = nil } }
            )) { Button("OK") { player.problem = nil } } message: { Text(player.problem ?? "") }
        }
    }
}

private struct LibraryTile: View {
    let number: Int
    let file: SpriteFile?
    let current: Bool
    @State private var image: CGImage?
    @State private var unavailable = false

    var body: some View {
        VStack(spacing: 5) {
            if unavailable {
                Image(systemName: "photo.badge.exclamationmark")
                    .frame(width: 65, height: 65)
            } else if file != nil {
                SpriteImage(image: image, size: 65)
            } else {
                Image(systemName: "plus.circle")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .frame(width: 65, height: 65)
            }
            Text(String(format: "#%03d", number))
                .font(.system(.caption2, design: .monospaced, weight: .medium))
                .foregroundStyle(.secondary)
            Text(Catalog.name(number))
                .font(.system(.footnote, design: .rounded, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .foregroundStyle(Color.ink)
        .background(current ? Color.actionBlue.opacity(0.10) : Color.ink.opacity(0.045),
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            if current { RoundedRectangle(cornerRadius: 16).stroke(Color.actionBlue, lineWidth: 2) }
        }
        .task(id: file) {
            image = nil
            unavailable = false
            guard let file else { return }
            let thumb = await file.loadThumbnail()
            if !Task.isCancelled {
                image = thumb
                unavailable = thumb == nil
            }
        }
    }
}

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Choose a Pokémon") {
                    Text("Open Browse Pokémon and tap a name. Sprites load from PokéAPI’s GitHub repository. Swipe the main sprite to switch, or tap the version below its name to choose a different style.")
                    Text("Use On device to see local sprites. Touch and hold a Pokémon to assign your own file, or add a folder of numbered files.")
                }
                Section("On the island") {
                    Text("Tap the black preview to expand it. The animation loops inside Sprite Isle.")
                    Text("Tap Let’s Go! and leave the app. On an iPhone with Dynamic Island, press and hold the island, then tap the sprite for a short reaction. On iPad and other iPhones, use the Lock Screen.")
                    Text("iOS controls the timing and duration of Live Activities. The sprite holds a pose between updates. Return to Sprite Isle to switch or end the activity.")
                }
                Section("Library") {
                    Text("The starter is a pixel adaptation of the Dratini reference. Names and form identifiers come from PokéAPI. The online gallery requests images directly from GitHub. Your own files stay on your device.")
                    if let url = Bundle.main.url(forResource: "PokeAPI-LICENSE", withExtension: "md"),
                       let notice = try? String(contentsOf: url, encoding: .utf8) {
                        DisclosureGroup("PokéAPI credits") {
                            Text(verbatim: notice).font(.footnote)
                        }
                    }
                }
            }
            .navigationTitle("Sprite Isle")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

struct VersionView: View {
    let player: Player
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            let rows = player.variants.filter { query.isEmpty || $0.label.localizedCaseInsensitiveContains(query) }
            List(rows) { file in
                Button {
                    Task {
                        await player.select(file)
                        if player.problem == nil { dismiss() }
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: file == player.selected ? "checkmark.circle.fill" :
                                file.url.isFileURL ? "folder" : "cloud")
                            .foregroundStyle(Color.actionBlue)
                        Text(file.label)
                            .foregroundStyle(Color.ink)
                        Spacer()
                        Text(file.url.pathExtension.uppercased())
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
                .disabled(player.busy)
            }
            .overlay { if player.busy { ProgressView().padding().background(.regularMaterial, in: Capsule()) } }
            .navigationTitle(Catalog.name(player.selected.number))
            .searchable(text: $query, prompt: "Game, form or style")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .alert("Version unavailable", isPresented: Binding(
                get: { player.problem != nil }, set: { if !$0 { player.problem = nil } }
            )) { Button("OK") { player.problem = nil } } message: { Text(player.problem ?? "") }
        }
    }
}
