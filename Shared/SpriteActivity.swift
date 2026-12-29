import Foundation
import ActivityKit
import AppIntents

struct SpriteAttributes: ActivityAttributes {
    typealias ContentState = IslandState
    // Stable across pose changes and switches within the same Live Activity.
    var sessionID = UUID()
}

struct PlaySpriteIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Play sprite"
    static var isDiscoverable: Bool = false

    func perform() async throws -> some IntentResult {
        for activity in Activity<SpriteAttributes>.activities {
            var state = activity.content.state
            state.beat += 1
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
        return .result()
    }
}
