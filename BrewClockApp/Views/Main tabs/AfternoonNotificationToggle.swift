import SwiftUI

struct AfternoonNotificationToggle: View {
    let viewModel: AfternoonTabViewModel

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.appAccentCool.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: "bell.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.appAccentCool)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Caffeine cutoff reminder")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Get notified 15 min before cutoff")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.appTextSecondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { viewModel.settings.notifyLastCoffee },
                set: { viewModel.toggleLastCoffeeNotification($0) }
            ))
            .tint(Color.appAccentCool)
        }
        .padding(16)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }
}
