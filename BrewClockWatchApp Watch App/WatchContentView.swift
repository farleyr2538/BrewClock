import SwiftUI

/// Vertically paged root view: countdown first, cortisol curve below.
struct WatchContentView: View {
    @Environment(WatchSessionManager.self) private var sessionManager

    var body: some View {
        TabView {
            WatchCountdownPage(snapshot: sessionManager.snapshot)
            WatchChartPage(snapshot: sessionManager.snapshot)
        }
        .tabViewStyle(.verticalPage)
    }
}

/// Mirrors the widget state machine: waiting for today's data, counting down,
/// ready, or (after 6 hours awake) window passed.
enum MorningPhase {
    case waiting
    case countingDown
    case ready
    case windowPassed

    init(snapshot: WidgetSnapshot?, at date: Date) {
        guard let snapshot, snapshot.isValid(on: date) else {
            self = .waiting
            return
        }
        let minutesSinceWake = date.timeIntervalSince(snapshot.wakeTime) / 60
        if minutesSinceWake >= 6 * 60 {
            self = .windowPassed
        } else if date >= snapshot.caffeineTime {
            self = .ready
        } else {
            self = .countingDown
        }
    }
}

struct WatchCountdownPage: View {
    let snapshot: WidgetSnapshot?

    var body: some View {
        Group {
            if let snapshot {
                // .id forces TimelineView (and Text(timerInterval:)) to recreate
                // immediately when caffeineTime changes, bypassing the frozen-between-
                // ticks behaviour that would otherwise delay the update by up to a minute.
                TimelineView(.everyMinute) { context in
                    content(snapshot: snapshot, at: context.date)
                }
                .id(snapshot.caffeineTime)
            } else {
                WatchWaitingView()
            }
        }
        .navigationTitle("Brew Clock")
    }

    @ViewBuilder
    private func content(snapshot: WidgetSnapshot, at date: Date) -> some View {
        switch MorningPhase(snapshot: snapshot, at: date) {
        case .waiting:
            WatchWaitingView()
        case .windowPassed:
            WatchWindowPassedView()
        case .ready:
            VStack(spacing: 8) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Color.appCoffeeGreen)
                Text("Coffee OK")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        case .countingDown:
            countdown(snapshot: snapshot, at: date)
        }
    }

    private func countdown(snapshot: WidgetSnapshot, at date: Date) -> some View {
        let minutesSinceWake = date.timeIntervalSince(snapshot.wakeTime) / 60
        let caffeineMinutes = snapshot.caffeineTime.timeIntervalSince(snapshot.wakeTime) / 60
        let statusColor = CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )

        return VStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text("FIRST COFFEE")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.appTextMuted)
                    .tracking(1)
            }

            Text(timerInterval: snapshot.wakeTime...snapshot.caffeineTime, countsDown: true)
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.appTextPrimary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text("Coffee at \(snapshot.caffeineTime, format: .dateTime.hour().minute())")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
        }
    }
}

struct WatchChartPage: View {
    let snapshot: WidgetSnapshot?

    var body: some View {
        Group {
            if let snapshot {
                TimelineView(.everyMinute) { context in
                    content(snapshot: snapshot, at: context.date)
                }
                .id(snapshot.caffeineTime)
            } else {
                WatchWaitingView()
            }
        }
        .navigationTitle("Cortisol")
    }

    @ViewBuilder
    private func content(snapshot: WidgetSnapshot, at date: Date) -> some View {
        switch MorningPhase(snapshot: snapshot, at: date) {
        case .waiting:
            WatchWaitingView()
        case .windowPassed:
            WatchWindowPassedView()
        case .ready, .countingDown:
            chart(snapshot: snapshot, at: date)
        }
    }

    private func chart(snapshot: WidgetSnapshot, at date: Date) -> some View {
        let minutesSinceWake = date.timeIntervalSince(snapshot.wakeTime) / 60
        let caffeineMinutes = snapshot.caffeineTime.timeIntervalSince(snapshot.wakeTime) / 60
        let statusColor = CaffeineModel.caffeineColor(
            minutesSinceWake: minutesSinceWake,
            caffeineMinutes: caffeineMinutes
        )
        let remaining = Int(ceil(caffeineMinutes - minutesSinceWake))

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(remaining <= 0 ? "Coffee OK" : "Wait \(remaining)m")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
            }

            MorningMiniChart(date: date, wakeTime: snapshot.wakeTime, caffeineTime: snapshot.caffeineTime)

            Text("Coffee at \(snapshot.caffeineTime, format: .dateTime.hour().minute())")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.appTextMuted)
        }
        .padding(.horizontal, 4)
    }
}

/// Shown until the iPhone has confirmed a wake time for today.
struct WatchWaitingView: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 30))
                .foregroundStyle(Color.appTextMuted)
            Text("No wake time yet")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.appTextSecondary)
            Text("Waiting for today's data from your iPhone")
                .font(.system(size: 11))
                .foregroundStyle(Color.appTextMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal)
    }
}

/// Shown once the 6-hour morning window is over.
struct WatchWindowPassedView: View {
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.appCoffeeGreen.opacity(0.15))
                    .frame(width: 64, height: 64)
                Circle()
                    .fill(Color.appCoffeeGreen)
                    .frame(width: 48, height: 48)
                Image(systemName: "checkmark")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)
            }
            Text("Drink coffee freely")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
        }
    }
}
