import Foundation
import WidgetKit

struct MorningEntry: TimelineEntry {
    let date: Date
    let wakeTime: Date
    let caffeineTime: Date
    /// False when we don't have a wake time confirmed for the entry's day —
    /// views show a "no wake time yet" state instead of stale numbers.
    let isWakeTimeForToday: Bool
}

struct MorningTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> MorningEntry {
        Self.sampleEntry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (MorningEntry) -> Void) {
        // The widget gallery should always show meaningful sample content.
        completion(context.isPreview ? Self.sampleEntry(at: Date()) : currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MorningEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        let snapshot = WidgetSnapshot.load()

        guard let snapshot, snapshot.isValid(on: now) else {
            // No wake time confirmed for today. Show the waiting state and
            // re-check hourly; the app also force-reloads all timelines the
            // moment new data arrives (foreground or HealthKit background).
            var entries: [MorningEntry] = []
            for offset in stride(from: 0, through: 4, by: 1) {
                let date = calendar.date(byAdding: .hour, value: offset, to: now) ?? now
                entries.append(MorningEntry(date: date, wakeTime: date, caffeineTime: date, isWakeTimeForToday: false))
            }
            completion(Timeline(entries: entries, policy: .atEnd))
            return
        }

        let wakeTime = snapshot.wakeTime
        let caffeineTime = snapshot.caffeineTime

        // Update every 5 minutes for the next 4 hours so the chart's "now" dot
        // and the status countdown advance visually without us using the app's
        // refresh budget too aggressively.
        var dates: [Date] = []
        for offset in stride(from: 0, through: 60 * 4, by: 5) {
            dates.append(calendar.date(byAdding: .minute, value: offset, to: now) ?? now)
        }

        // Add exact entries at state transitions so views flip from
        // "counting down" to "ready" (and to "window passed") on time rather
        // than up to 5 minutes late. Midnight matters too: the confirmation
        // expires with the day, at which point views revert to waiting.
        let windowEnd = wakeTime.addingTimeInterval(6 * 3600)
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        if let lastDate = dates.last {
            for transition in [caffeineTime, windowEnd, startOfTomorrow] where transition > now && transition < lastDate {
                dates.append(transition)
            }
        }
        dates.sort()

        let entries = dates.map {
            MorningEntry(
                date: $0,
                wakeTime: wakeTime,
                caffeineTime: caffeineTime,
                isWakeTimeForToday: $0 < startOfTomorrow
            )
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func currentEntry() -> MorningEntry {
        let now = Date()
        if let snapshot = WidgetSnapshot.load() {
            return MorningEntry(
                date: now,
                wakeTime: snapshot.wakeTime,
                caffeineTime: snapshot.caffeineTime,
                isWakeTimeForToday: snapshot.isValid(on: now)
            )
        }
        return MorningEntry(date: now, wakeTime: now, caffeineTime: now, isWakeTimeForToday: false)
    }

    static func sampleEntry(at date: Date) -> MorningEntry {
        // Used for previews / placeholder / first-run gallery: pretend the user
        // woke up 75 minutes ago with a 90-minute caffeine delay.
        let wake = Calendar.current.date(byAdding: .minute, value: -75, to: date) ?? date
        let caffeine = Calendar.current.date(byAdding: .minute, value: 90, to: wake) ?? date
        return MorningEntry(date: date, wakeTime: wake, caffeineTime: caffeine, isWakeTimeForToday: true)
    }
}
