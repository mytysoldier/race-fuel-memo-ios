import ActivityKit
import WidgetKit
import SwiftUI

@main
struct RaceDayWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RaceDayActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 5) {
                Text(context.attributes.raceName).font(.headline)
                if context.isStale {
                    Text("Race Day画面を開いて予定を更新").font(.caption)
                } else {
                    Text(context.state.paused ? String(localized: "一時停止中") : String(localized: "予定に基づく次のイベント")).font(.caption)
                    Text(context.state.checkpoint).font(.subheadline)
                    Text(context.state.fuel).font(.subheadline)
                    Text(context.state.cutoff).font(.caption)
                }
            }.padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text(context.attributes.raceName).lineLimit(1) }
                DynamicIslandExpandedRegion(.bottom) {
                    if context.isStale { Text("Race Dayを開いて更新") }
                    else { VStack(alignment: .leading) { Text(context.state.checkpoint); Text(context.state.fuel) } }
                }
            } compactLeading: { Image(systemName: "figure.run") }
            compactTrailing: { Image(systemName: context.isStale ? "exclamationmark.circle" : "flag") }
            minimal: { Image(systemName: "figure.run") }
        }
    }
}
