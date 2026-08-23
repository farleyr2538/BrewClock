import SwiftUI
import WidgetKit

struct WatchChartWidget: Widget {
    let kind: String = "WatchChartWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MorningTimelineProvider()) { entry in
            WatchChartWidgetView(entry: entry)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("Cortisol Curve")
        .description("A compact view of your morning cortisol curve.")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct WatchChartWidgetView: View {
    let entry: MorningEntry

    private var minutesSinceWake: Double {
        entry.date.timeIntervalSince(entry.wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        entry.caffeineTime.timeIntervalSince(entry.wakeTime) / 60
    }

    // Matches the iOS widgets: after 6 hours the curve is no longer meaningful.
    private var isWindowPassed: Bool {
        minutesSinceWake >= 6 * 60
    }

    private var statusColor: Color {
        CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )
    }

    private var headline: String {
        let remaining = Int(ceil(caffeineMinutes - minutesSinceWake))
        if remaining <= 0 { return "Coffee OK" }
        return "Wait \(remaining)m"
    }

    var body: some View {
        if !entry.isWakeTimeForToday {
            VStack(alignment: .leading, spacing: 2) {
                Label("No wake time yet", systemImage: "moon.zzz.fill")
                    .font(.headline)
                Text("Waiting for today's data")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if isWindowPassed {
            VStack(alignment: .leading, spacing: 2) {
                Label("Coffee OK", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Color.appCoffeeGreen)
                Text("Drink coffee freely")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                    Text(headline)
                        .font(.system(size: 13, weight: .semibold))
                }
                MorningMiniChart(date: entry.date, wakeTime: entry.wakeTime, caffeineTime: entry.caffeineTime)
            }
        }
    }
}

#Preview("Chart", as: .accessoryRectangular) {
    WatchChartWidget()
} timeline: {
    MorningTimelineProvider.sampleEntry(at: Date())
}
