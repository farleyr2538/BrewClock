import Charts
import SwiftUI
import WidgetKit

struct MorningChartWidget: Widget {
    let kind: String = "MorningChartWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MorningTimelineProvider()) { entry in
            MorningChartWidgetView(entry: entry)
                .containerBackground(Color.appBg, for: .widget)
        }
        .configurationDisplayName("Cortisol Curve")
        .description("A compact view of your morning cortisol curve.")
        .supportedFamilies([.systemSmall])
    }
}

private struct WidgetCortisolPoint: Identifiable {
    let id: Int
    let minutes: Double
    let level: Double
}

struct MorningChartWidgetView: View {
    let entry: MorningEntry

    private var minutesSinceWake: Double {
        entry.date.timeIntervalSince(entry.wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        entry.caffeineTime.timeIntervalSince(entry.wakeTime) / 60
    }

    private var minMinutes: Double { min(0, minutesSinceWake - 10) }
    private var maxMinutes: Double { max(180, minutesSinceWake + 10) }

    private var dataPoints: [WidgetCortisolPoint] {
        var points: [WidgetCortisolPoint] = []
        var t = minMinutes
        var id = 0
        while t <= maxMinutes {
            points.append(WidgetCortisolPoint(
                id: id,
                minutes: t,
                level: CaffeineModel.cortisolLevel(minutesSinceWake: t)
            ))
            t += 4
            id += 1
        }
        return points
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

    private var currentLevel: Double {
        CaffeineModel.cortisolLevel(minutesSinceWake: max(0, minutesSinceWake))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(headline)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
            }

            Chart {
                ForEach(dataPoints) { point in
                    AreaMark(
                        x: .value("Minutes", point.minutes),
                        yStart: .value("Zero", 0),
                        yEnd: .value("Level", point.level)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.appAccent.opacity(0.25), Color.appAccent.opacity(0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
                }

                ForEach(dataPoints) { point in
                    LineMark(
                        x: .value("Minutes", point.minutes),
                        y: .value("Level", point.level)
                    )
                    .foregroundStyle(Color.appAccent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                }

                if caffeineMinutes >= minMinutes && caffeineMinutes <= maxMinutes {
                    RuleMark(x: .value("Coffee", caffeineMinutes))
                        .foregroundStyle(Color.appCoffeeGreen.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }

                if minutesSinceWake >= minMinutes && minutesSinceWake <= maxMinutes {
                    PointMark(
                        x: .value("Now", minutesSinceWake),
                        y: .value("Level", currentLevel)
                    )
                    .foregroundStyle(.white)
                    .symbolSize(70)

                    PointMark(
                        x: .value("Now", minutesSinceWake),
                        y: .value("Level", currentLevel)
                    )
                    .foregroundStyle(statusColor)
                    .symbolSize(35)
                }
            }
            .chartLegend(.hidden)
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartXScale(domain: minMinutes...maxMinutes)
            .chartYScale(domain: 0...1.1)

            Text(timeLabel)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.appTextMuted)
                .lineLimit(1)
        }
    }

    private var timeLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "Coffee \(formatter.string(from: entry.caffeineTime))"
    }
}

#Preview(as: .systemSmall) {
    MorningChartWidget()
} timeline: {
    MorningTimelineProvider.sampleEntry(at: Date())
}
