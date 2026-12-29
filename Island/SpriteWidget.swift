import UIKit
import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct IslandWidgets: WidgetBundle {
    var body: some Widget { SpriteWidget() }
}

struct SpriteWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpriteAttributes.self) { context in
            ExpandedSprite(state: context.state)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .activityBackgroundTint(.black)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PlaySpriteButton(state: context.state)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    SpriteNumber(state: context.state)
                        .frame(height: 44)
                }
            } compactLeading: {
                CompactSprite(state: context.state, size: 23)
            } compactTrailing: {
                Color.clear.frame(width: 1, height: 1)
            } minimal: {
                CompactSprite(state: context.state, size: 21)
            }
            .keylineTint(.indigo)
        }
    }
}

private struct CompactSprite: View {
    let state: IslandState
    let size: CGFloat

    var body: some View {
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) {
            AdaptiveSprite(state: state, size: size)
        } else {
            IslandSprite(state: state, size: size)
        }
        #else
        IslandSprite(state: state, size: size)
        #endif
    }
}

#if compiler(>=6.4)
@available(iOS 27.0, *)
private struct AdaptiveSprite: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var limited
    let state: IslandState
    let size: CGFloat

    var body: some View {
        // Leave room for the bounce when other Live Activities share the island.
        IslandSprite(state: state, size: limited ? 20 : size)
    }
}
#endif

private struct ExpandedSprite: View {
    let state: IslandState

    var body: some View {
        HStack {
            PlaySpriteButton(state: state)
            Spacer()
            SpriteNumber(state: state)
        }
    }
}

private struct PlaySpriteButton: View {
    let state: IslandState

    var body: some View {
        Button(intent: PlaySpriteIntent()) {
            IslandSprite(state: state, size: 32)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play sprite \(state.number)")
    }
}

private struct SpriteNumber: View {
    let state: IslandState

    var body: some View {
        Text(verbatim: state.label)
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
    }
}

private struct IslandSprite: View {
    let state: IslandState
    let size: CGFloat

    var body: some View {
        // Give WidgetKit a single small, predecoded frame per update.
        if state.poses.indices.contains(state.pose),
           let image = UIImage(data: state.poses[state.pose], scale: 2) {
            Image(uiImage: image)
                .renderingMode(.original)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityLabel("Sprite \(state.number)")
        } else {
            Image(systemName: "sparkles")
                .foregroundStyle(.white)
                .frame(width: size, height: size)
        }
    }
}
