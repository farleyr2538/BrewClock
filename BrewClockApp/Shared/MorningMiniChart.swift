import Charts
import SwiftUI

private struct MiniChartPoint: Identifiable {
    let id: Int
    let minutes: Double
    let level: Double
}

/// Compact cortisol curve shared by the watch app and the watch widgets.
/// Mirrors the iOS widget's chart: area + line, a dashed rule at the
/// recommended coffee time, and a two-tone dot marking "now".
struct MorningMiniChart: View {
    let date: Date
    let wakeTime: Date
    let caffeineTime: Date

    private var minutesSinceWake: Double {
        date.timeIntervalSince(wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        caffeineTime.timeIntervalSince(wakeTime) / 60
    }

    private var minMinutes: Double { min(0, minutesSinceWake - 10) }
    private var maxMinutes: Double { max(180, minutesSinceWake + 10) }

    private var statusColor: Color {
        CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )
    }

    private var currentLevel: Double {
        CaffeineModel.cortisolLevel(minutesSinceWake: max(0, minutesSinceWake))
    }

    private var dataPoints: [MiniChartPoint] {
        var points: [MiniChartPoint] = []
        var t = minMinutes
        var id = 0
        while t <= maxMinutes {
            points.append(MiniChartPoint(
                id: id,
                minutes: t,
                level: CaffeineModel.cortisolLevel(minutesSinceWake: t)
            ))
            t += 4
            id += 1
        }
        return points
    }

    var body: some View {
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
    }
}
