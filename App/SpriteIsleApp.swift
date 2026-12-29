import SwiftUI

@main
struct SpriteIsleApp: App {
    @State private var player = Player()

    var body: some Scene {
        WindowGroup {
            CompanionView(player: player)
                .preferredColorScheme(.light)
        }
    }
}
