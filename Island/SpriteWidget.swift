import UIKit
import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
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
                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedSprite(state: context.state)
                        .padding(.horizontal, 12)
                }
            } compactLeading: {
                CompactSprite(state: context.state, size: 23)
            } compactTrailing: {
                EmptyView()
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
            Button(intent: PlaySpriteIntent()) {
                IslandSprite(state: state, size: 33)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play sprite \(state.number)")
            Spacer()
            Text(state.label)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
    }
}

private struct IslandSprite: View {
    let state: IslandState
    let size: CGFloat

    var body: some View {
        // A single ActivityKit update per tap. WidgetKit controls the transition.
        ZStack {
            ForEach(state.poses.indices, id: \.self) { index in
                if let image = UIImage(data: state.poses[index]) {
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .opacity(index == state.pose ? 1 : 0)
                }
            }
        }
        .frame(width: size, height: size)
        .offset(y: state.beat.isMultiple(of: 2) ? 0 : -2)
        .animation(.easeInOut(duration: 0.16).repeatCount(5, autoreverses: true), value: state.beat)
        .accessibilityLabel("Sprite \(state.number)")
    }
}
