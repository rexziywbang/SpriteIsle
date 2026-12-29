import ActivityKit
import Foundation
import Observation

@MainActor @Observable
final class IslandSession {
    private(set) var current: IslandState?
    private var observer: Task<Void, Never>?

    func refresh() {
        observer?.cancel()
        let activity = Activity<SpriteAttributes>.activities.first
        current = activity?.content.state
        guard let activity else { return }
        observer = Task {
            for await status in activity.activityStateUpdates {
                if Task.isCancelled { return }
                if status == .dismissed || status == .ended {
                    current = nil
                    return
                }
            }
        }
    }

    func show(_ state: IslandState) async throws {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            throw SessionError.disabled
        }
        let content = ActivityContent(state: state, staleDate: nil)
        if let active = Activity<SpriteAttributes>.activities.first {
            await active.update(content)
        } else {
            _ = try Activity<SpriteAttributes>.request(attributes: SpriteAttributes(), content: content, pushType: nil)
        }
        refresh()
    }

    func stop() async {
        for activity in Activity<SpriteAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        refresh()
    }

    private enum SessionError: LocalizedError {
        case disabled
        var errorDescription: String? {
            "Allow Live Activities for Sprite Isle in Settings, then try again."
        }
    }
}
