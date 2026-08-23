import SwiftUI
import WidgetKit

struct WatchCountdownWidget: Widget {
    let kind: String = "WatchCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MorningTimelineProvider()) { entry in
            WatchCountdownWidgetView(entry: entry)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("Coffee Countdown")
        .description("A live countdown to your first coffee of the day.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryCorner, .accessoryInline])
    }
}

struct WatchCountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MorningEntry

    private var minutesSinceWake: Double {
        entry.date.timeIntervalSince(entry.wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        entry.caffeineTime.timeIntervalSince(entry.wakeTime) / 60
    }

    // Matches the iOS widgets: after 6 hours the morning countdown is no
    // longer meaningful.
    private var isWindowPassed: Bool {
        minutesSinceWake >= 6 * 60
    }

    private var isReady: Bool {
        entry.date >= entry.caffeineTime
    }

    private var isWaiting: Bool {
        !entry.isWakeTimeForToday
    }

    private var statusColor: Color {
        CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            circularView
        case .accessoryCorner:
            cornerView
        case .accessoryInline:
            inlineView
        default:
            rectangularView
        }
    }

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            if isWaiting {
                Label("No wake time yet", systemImage: "moon.zzz.fill")
                    .font(.headline)
                Text("Waiting for today's data")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if isWindowPassed || isReady {
                Label("Coffee OK", systemImage: "cup.and.saucer.fill")
                    .font(.headline)
                    .foregroundStyle(Color.appCoffeeGreen)
                Text("Drink coffee freely")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 4) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                    Text("FIRST COFFEE")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .tracking(1)
                }
                Text(timerInterval: entry.wakeTime...entry.caffeineTime, countsDown: true)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("Coffee at \(entry.caffeineTime, format: .dateTime.hour().minute())")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            if isWaiting {
                Image(systemName: "moon.zzz.fill")
                    .font(.title2)
            } else if isWindowPassed || isReady {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.title2)
                    .foregroundStyle(Color.appCoffeeGreen)
            } else {
                ProgressView(timerInterval: entry.wakeTime...entry.caffeineTime, countsDown: true) {
                    Image(systemName: "cup.and.saucer.fill")
                } currentValueLabel: {
                    Text(timerInterval: entry.wakeTime...entry.caffeineTime, countsDown: true)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.5)
                }
                .progressViewStyle(.circular)
                .tint(statusColor)
            }
        }
    }

    private var cornerView: some View {
        Image(systemName: isWaiting ? "moon.zzz.fill" : "cup.and.saucer.fill")
            .font(.title.bold())
            .foregroundStyle(isWaiting ? Color.secondary : statusColor)
            .widgetLabel {
                if isWaiting {
                    Text("No wake time")
                } else if isWindowPassed || isReady {
                    Text("Coffee OK")
                } else {
                    Text(timerInterval: entry.wakeTime...entry.caffeineTime, countsDown: true)
                }
            }
    }

    private var inlineView: some View {
        Group {
            if isWaiting {
                Text("No wake time yet")
            } else if isWindowPassed || isReady {
                Label("Coffee OK", systemImage: "cup.and.saucer.fill")
            } else {
                Label {
                    Text("Coffee at \(entry.caffeineTime, format: .dateTime.hour().minute())")
                } icon: {
                    Image(systemName: "cup.and.saucer.fill")
                }
            }
        }
    }
}

#Preview("Counting Down", as: .accessoryRectangular) {
    WatchCountdownWidget()
} timeline: {
    MorningTimelineProvider.sampleEntry(at: Date())
}

#Preview("Circular", as: .accessoryCircular) {
    WatchCountdownWidget()
} timeline: {
    MorningTimelineProvider.sampleEntry(at: Date())
}
