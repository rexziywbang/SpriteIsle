import SwiftUI

struct CompanionView: View {
    let player: Player
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false
    @State private var showingLibrary = false
    @State private var showingHelp = false
    @State private var frame = 0

    private var currentFrame: CGImage? {
        guard let frames = player.clip?.frames else { return nil }
        return frames[frame % frames.count].image
    }

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let width = proxy.size.width
            // Only the background extends behind system UI. WidgetKit places the real activity.
            let header: CGFloat = 62
            ZStack(alignment: .top) {
                Sunset().ignoresSafeArea()
                ViewThatFits(in: .vertical) {
                    content(height: height - header, width: width)
                    ScrollView { content(height: 580, width: width) }
                }
                .padding(.top, header)
                .frame(maxWidth: 540)
                if expanded {
                    Color.black.opacity(0.08)
                        .onTapGesture { togglePreview() }
                }
                preview(width: width)
                    .padding(.top, 8)
            }
            .frame(width: width, height: height)
        }
        .foregroundStyle(Color.ink)
        .buttonStyle(.plain)
        .task { await player.restore() }
        .task(id: PlaybackKey(url: player.selected.url, paused: reduceMotion || phase != .active || showingLibrary || showingHelp)) {
            frame = 0
            guard !reduceMotion, phase == .active, !showingLibrary, !showingHelp,
                  let frames = player.clip?.frames, frames.count > 1 else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(frames[frame % frames.count].duration)) }
                catch { return }
                frame = (frame + 1) % frames.count
            }
        }
        .onChange(of: phase) { _, value in
            if value == .active { player.refresh() }
        }
        .sheet(isPresented: $showingLibrary) { LibraryView(player: player) }
        .sheet(isPresented: $showingHelp) { HelpView() }
        .alert("Sprite Isle", isPresented: Binding(
            get: { player.problem != nil && !showingLibrary },
            set: { if !$0 { player.problem = nil } }
        )) { Button("OK") { player.problem = nil } } message: { Text(player.problem ?? "") }
    }

    private func togglePreview() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.32)) { expanded.toggle() }
    }

    private func preview(width: CGFloat) -> some View {
        Button(action: togglePreview) {
            HStack {
                SpriteImage(image: currentFrame, size: expanded ? 34 : 22)
                Spacer()
                if expanded {
                    Text(String(format: "NO. %03d", player.selected.number))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, expanded ? 26 : 10)
            .padding(.top, expanded ? 22 : 0)
            .frame(width: expanded ? min(width - 22, 480) : 194, height: expanded ? 90 : 37)
            .background(.black, in: RoundedRectangle(cornerRadius: expanded ? 40 : 19, style: .continuous))
            .shadow(color: .black.opacity(expanded ? 0.19 : 0), radius: 14, y: 9)
        }
        .accessibilityLabel(expanded ? "Collapse island preview" : "Expand island preview")
    }

    private func content(height: CGFloat, width: CGFloat) -> some View {
        let short = height < 640
        let artSize = min(width * 0.45, max(108, min(220, height * 0.235)))
        return VStack(spacing: 0) {
            HStack {
                Text("Sprite Isle")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .kerning(-1)
                Spacer()
                Button { showingHelp = true } label: {
                    Image(systemName: "questionmark")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .frame(width: 36, height: 36)
                        .background(.white.opacity(0.48), in: Circle())
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("How to use Sprite Isle")
            }
            .opacity(expanded ? 0 : 1)
            .accessibilityHidden(expanded)
            Spacer(minLength: 14)
            HStack(spacing: 0) {
                arrow(-1)
                Spacer(minLength: 0)
                ZStack {
                    Glint().fill(.white).frame(width: 21, height: 21)
                        .offset(x: -artSize * 0.55, y: -artSize * 0.32)
                    Glint().fill(.yellow).frame(width: 14, height: 14)
                        .offset(x: artSize * 0.59, y: artSize * 0.26)
                    Glint().fill(.white).frame(width: 12, height: 12)
                        .offset(x: artSize * 0.56, y: -artSize * 0.45)
                    SpriteImage(image: currentFrame, size: artSize)
                }
                .accessibilityHidden(true)
                Spacer(minLength: 0)
                arrow(1)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 32).onEnded { value in
                if abs(value.translation.width) > abs(value.translation.height) {
                    advance(value.translation.width < 0 ? 1 : -1)
                }
            })
            Ellipse().fill(Color.ink.opacity(0.14))
                .frame(width: artSize * 0.78, height: artSize * 0.069)
                .padding(.top, 12)
            Spacer(minLength: short ? 14 : 24)
            Text(String(format: "NO. %03d", player.selected.number))
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .tracking(2)
            Text(Catalog.name(player.selected.number))
                .font(.system(size: short ? 34 : 42, weight: .black, design: .rounded))
                .kerning(-1)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
            if player.variants.count > 1 {
                Menu {
                    ForEach(player.variants) { file in
                        Button { Task { await player.select(file) } } label: {
                            if file == player.selected { Label(file.label, systemImage: "checkmark") }
                            else { Text(file.label) }
                        }
                    }
                } label: {
                    HStack {
                        Text(player.selected.label).lineLimit(1)
                        Image(systemName: "chevron.down")
                    }
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.white.opacity(0.52), in: Capsule())
                }
                .padding(.top, 6)
            }
            Spacer(minLength: short ? 18 : 27)
            action
            Spacer(minLength: short ? 20 : 34)
            libraryButton
                .padding(.bottom, 16)
        }
        .padding(.horizontal, width < 354 ? 16 : 25)
        .frame(minHeight: max(0, height))
    }

    private func advance(_ step: Int) {
        guard !player.busy else { return }
        if player.catalog.numbers.count == 1 { showingLibrary = true }
        else { Task { await player.step(step) } }
    }

    private func arrow(_ amount: Int) -> some View {
        Button { advance(amount) } label: { PixelArrow(left: amount < 0) }
            .accessibilityLabel(player.catalog.numbers.count == 1 ? "Browse Pokémon" : amount < 0 ? "Previous sprite" : "Next sprite")
    }

    private var action: some View {
        VStack(spacing: 17) {
            Button { Task { await player.toggle() } } label: {
                Group {
                    if player.busy {
                        ProgressView().tint(.white)
                    } else {
                        Text(player.isLive ? "END ACTIVITY" : player.live == nil ? "LET’S GO!" : "SWITCH SPRITE")
                            .font(.system(size: 19, weight: .black, design: .rounded))
                            .tracking(0.8)
                    }
                }
                .foregroundStyle(.white)
                .frame(maxWidth: 222, minHeight: 54)
                .background(player.isLive ? Color.ink : Color.actionBlue, in: Capsule())
                .background(Capsule().fill(Color(red: 0.13, green: 0.15, blue: 0.59)).offset(y: 4))
            }
            .disabled(player.busy || player.clip == nil)
            if let live = player.live {
                HStack(spacing: 6) {
                    Circle().fill(.green).frame(width: 8, height: 8)
                    Text("\(Catalog.name(live.number)) is live").lineLimit(1)
                    if !player.isLive {
                        Button("End") { Task { await player.end() } }.underline()
                    }
                }
            } else {
                Text("Starts a Live Activity")
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .medium))
    }

    private var libraryButton: some View {
        Button { showingLibrary = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.ink, in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Browse Pokémon").font(.system(.headline, design: .rounded, weight: .bold))
                    Text(player.catalog.numbers.count == 1 ? "Search or add a sprite folder" : "\(player.catalog.numbers.count) sprites available")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(Color.ink.opacity(0.75))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold))
            }
            .padding(16)
            .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .disabled(player.busy)
    }
}

private struct PlaybackKey: Equatable {
    let url: URL
    let paused: Bool
}
