import ActivityKit
import SwiftUI
import WidgetKit

struct GarageWidgetEntry: TimelineEntry {
    let date: Date
    let vehicleName: String
    let status: String
}

struct GarageWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> GarageWidgetEntry {
        GarageWidgetEntry(date: .now, vehicleName: "车辆", status: "状态待同步")
    }
    func getSnapshot(in context: Context, completion: @escaping (GarageWidgetEntry) -> Void) {
        completion(placeholder(in: context))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<GarageWidgetEntry>) -> Void) {
        let entry = placeholder(in: context)
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
    }
}

struct GarageStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GarageStatusWidget", provider: GarageWidgetProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                Text(entry.vehicleName).font(.headline)
                Text(entry.status).font(.caption).foregroundStyle(.secondary)
                Text("最近状态为占位数据").font(.caption2)
            }.padding()
        }
        .configurationDisplayName("车辆状态")
        .description("展示本地共享的最近车辆状态。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct GarageLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GarageActivityAttributes.self) { context in
            HStack {
                Text(context.attributes.vehicleName).font(.headline)
                Spacer()
                Text(context.state.statusText)
            }.padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) { Text(context.state.statusText) }
            } compactLeading: {
                Image(systemName: context.state.isLocked == true ? "lock.fill" : "car.fill")
            } compactTrailing: {
                Text(context.state.isLocked == true ? "已锁" : "车辆")
            } minimal: {
                Image(systemName: "car.fill")
            }
        }
    }
}

@main
struct GarageWidgetBundle: WidgetBundle {
    var body: some Widget { GarageStatusWidget(); GarageLiveActivityWidget() }
}
