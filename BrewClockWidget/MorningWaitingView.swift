import SwiftUI

/// Shown by the morning widgets when no wake time has been confirmed for
/// today yet — better to display nothing than yesterday's numbers.
struct MorningWaitingView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 28))
                .foregroundStyle(Color.appTextMuted)

            Text("No wake time yet")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.appTextSecondary)

            Text("Waiting for today's data")
                .font(.system(size: 10))
                .foregroundStyle(Color.appTextMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
