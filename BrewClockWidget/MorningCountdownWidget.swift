import SwiftUI
import WidgetKit

struct MorningCountdownWidget: Widget {
    let kind: String = "MorningCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MorningTimelineProvider()) { entry in
            MorningCountdownWidgetView(entry: entry)
                .containerBackground(Color.appBg, for: .widget)
        }
        .configurationDisplayName("Coffee Countdown")
        .description("A live countdown to your first coffee of the day.")
        .supportedFamilies([.systemSmall])
    }
}

struct MorningCountdownWidgetView: View {
    let entry: MorningEntry

    private var minutesSinceWake: Double {
        entry.date.timeIntervalSince(entry.wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        entry.caffeineTime.timeIntervalSince(entry.wakeTime) / 60
    }

    // Matches MorningTabViewModel.shouldShowMorningGraph: after 6 hours the
    // morning countdown is no longer meaningful.
    private var isWindowPassed: Bool {
        minutesSinceWake >= 6 * 60
    }

    private var isReady: Bool {
        entry.date >= entry.caffeineTime
    }

    private var statusColor: Color {
        CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )
    }

    var body: some View {
        if !entry.isWakeTimeForToday {
            MorningWaitingView()
        } else if isWindowPassed {
            windowPassedView
        } else if isReady {
            readyView
        } else {
            countdownView
        }
    }

    private var countdownView: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text("FIRST COFFEE")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.appTextMuted)
                    .tracking(1)
            }

            // The system keeps this text ticking every second on its own —
            // no timeline entries are spent on it. It stops at 0:00.
            Text(timerInterval: entry.wakeTime...entry.caffeineTime, countsDown: true)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.appTextPrimary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text(coffeeTimeLabel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
                .lineLimit(1)
        }
    }

    private var readyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Color.appCoffeeGreen)

            Text("Coffee OK")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.appTextPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // Miniature version of the "Cortisol window passed" state from MorningTab.
    private var windowPassedView: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.appCoffeeGreen.opacity(0.15))
                    .frame(width: 60, height: 60)

                Circle()
                    .fill(Color.appCoffeeGreen)
                    .frame(width: 45, height: 45)

                Image(systemName: "checkmark")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
            }

            Text("Drink coffee freely")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var coffeeTimeLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "Coffee at \(formatter.string(from: entry.caffeineTime))"
    }
}

#Preview("Counting Down", as: .systemSmall) {
    MorningCountdownWidget()
} timeline: {
    MorningTimelineProvider.sampleEntry(at: Date())
}

#Preview("Ready", as: .systemSmall) {
    MorningCountdownWidget()
} timeline: {
    let now = Date()
    let wake = Calendar.current.date(byAdding: .hour, value: -3, to: now) ?? now
    let caffeine = Calendar.current.date(byAdding: .minute, value: 90, to: wake) ?? now
    MorningEntry(date: now, wakeTime: wake, caffeineTime: caffeine, isWakeTimeForToday: true)
}

#Preview("Window Passed", as: .systemSmall) {
    MorningCountdownWidget()
} timeline: {
    let now = Date()
    let wake = Calendar.current.date(byAdding: .hour, value: -7, to: now) ?? now
    let caffeine = Calendar.current.date(byAdding: .minute, value: 90, to: wake) ?? now
    MorningEntry(date: now, wakeTime: wake, caffeineTime: caffeine, isWakeTimeForToday: true)
}

#Preview("No Wake Time Yet", as: .systemSmall) {
    MorningCountdownWidget()
} timeline: {
    let now = Date()
    MorningEntry(date: now, wakeTime: now, caffeineTime: now, isWakeTimeForToday: false)
}
