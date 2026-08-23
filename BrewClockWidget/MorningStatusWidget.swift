import SwiftUI
import WidgetKit

struct MorningStatusWidget: Widget {
    let kind: String = "MorningStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MorningTimelineProvider()) { entry in
            MorningStatusWidgetView(entry: entry)
                .containerBackground(Color.appBg, for: .widget)
        }
        .configurationDisplayName("Coffee Status")
        .description("Tracks your progress from wake-up to your first coffee.")
        .supportedFamilies([.systemSmall])
    }
}

struct MorningStatusWidgetView: View {
    let entry: MorningEntry

    private var minutesSinceWake: Double {
        entry.date.timeIntervalSince(entry.wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        entry.caffeineTime.timeIntervalSince(entry.wakeTime) / 60
    }

    private var progress: Double {
        guard caffeineMinutes > 0 else { return 1 }
        return max(0, min(1, minutesSinceWake / caffeineMinutes))
    }

    private var statusColor: Color {
        CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )
    }

    private var minutesRemaining: Int {
        max(0, Int(ceil(caffeineMinutes - minutesSinceWake)))
    }

    private var isReady: Bool { minutesSinceWake >= caffeineMinutes }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.appBorder, lineWidth: 6)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        statusColor,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 0) {
                    if isReady {
                        Image(systemName: "cup.and.saucer.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(statusColor)
                        Text("Ready")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                    } else {
                        Text("\(minutesRemaining)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.appTextPrimary)
                        Text("min")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }
            }
            .frame(width: 80, height: 80)

            Text(coffeeTimeLabel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
                .lineLimit(1)
        }
    }

    private var coffeeTimeLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return isReady ? "Coffee OK" : "Coffee at \(formatter.string(from: entry.caffeineTime))"
    }
}

#Preview(as: .systemSmall) {
    MorningStatusWidget()
} timeline: {
    MorningTimelineProvider.sampleEntry(at: Date())
}
