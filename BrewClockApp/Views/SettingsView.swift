import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: SettingsViewModel

    init(settings: AppSettings) {
        self._viewModel = State(initialValue: SettingsViewModel(settings: settings))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {

                    // Wake-up time
                    settingsSection(
                        icon: "clock.fill",
                        iconColor: .appAccent,
                        title: "Wake-Up Time",
                        description: "Set the time you woke up today. This determines your cortisol curve and caffeine window."
                    ) {
                        VStack(spacing: 10) {
                            datePickerCard(date: viewModel.wakeTimeBinding)
                            if viewModel.canRestoreHealthKitWakeTime {
                                healthKitRestoreButton(label: "Restore wake time from Apple Health") {
                                    viewModel.restoreHealthKitWakeTime()
                                }
                            }
                        }
                    }

                    // Bedtime
                    settingsSection(
                        icon: "moon.fill",
                        iconColor: .appAccentCool,
                        title: "Bedtime",
                        description: "When do you want to go to sleep? This is used to calculate your caffeine cutoff time."
                    ) {
                        VStack(spacing: 10) {
                            datePickerCard(date: viewModel.bedtimeBinding)
                            if viewModel.canRestoreHealthKitBedtime {
                                healthKitRestoreButton(label: "Restore bedtime from Apple Health") {
                                    viewModel.restoreHealthKitBedtime()
                                }
                            }
                        }
                    }

                    // HealthKit Integration
                    settingsSection(
                        icon: "heart.fill",
                        iconColor: .pink,
                        title: "HealthKit Integration",
                        description: "Automatically sync your wake-up time and bedtime from Apple Health sleep data."
                    ) {
                        VStack(spacing: 12) {
                            Toggle(isOn: viewModel.healthKitBinding) {
                                HStack(spacing: 8) {
                                    Image(systemName: viewModel.settings.useHealthKitData ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(viewModel.settings.useHealthKitData ? Color.pink : Color.appTextMuted)
                                    Text("Use Apple Health Data")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Color.appTextPrimary)
                                }
                            }
                            .tint(.pink)
                            .padding(16)
                            .background(Color.appBgCard)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.appBorder, lineWidth: 1)
                            )

                            if viewModel.settings.useHealthKitData {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "info.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Color.appAccentCool)
                                    Text("Your times will be automatically updated from your most recent sleep data when you open the app.")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Color.appTextSecondary)
                                        .lineSpacing(3)
                                }
                                .padding(12)
                                .background(Color.appAccentCool.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.appAccentCool.opacity(0.15), lineWidth: 1)
                                )
                            }
                        }
                    }

                    // Notifications
                    settingsSection(
                        icon: "bell.fill",
                        iconColor: .appAccentCool,
                        title: "Notifications",
                        description: "Get reminders for optimal coffee timing throughout your day."
                    ) {
                        VStack(spacing: 12) {
                            // Show notification type toggles first
                            VStack(alignment: .leading, spacing: 8) {
                                Text("NOTIFICATION TYPES")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.appTextMuted)
                                    .tracking(0.5)

                                VStack(spacing: 8) {
                                    Toggle(isOn: Binding(
                                        get: { viewModel.settings.notifyFirstCoffee },
                                        set: { viewModel.settings.notifyFirstCoffee = $0 }
                                    )) {
                                        HStack(spacing: 8) {
                                            Image(systemName: "cup.and.saucer.fill")
                                                .font(.system(size: 14))
                                                .foregroundStyle(Color.appCoffeeGreen)
                                                .frame(width: 24)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("Morning Coffee")
                                                    .font(.system(size: 15, weight: .medium))
                                                    .foregroundStyle(Color.appTextPrimary)
                                                Text("When cortisol dips (optimal time)")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(Color.appTextSecondary)
                                            }
                                        }
                                    }
                                    .tint(.appCoffeeGreen)
                                    .padding(16)
                                    .background(Color.appBgCard)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.appBorder, lineWidth: 1)
                                    )

                                    Toggle(isOn: Binding(
                                        get: { viewModel.settings.notifyLastCoffee },
                                        set: { viewModel.settings.notifyLastCoffee = $0 }
                                    )) {
                                        HStack(spacing: 8) {
                                            Image(systemName: "moon.fill")
                                                .font(.system(size: 14))
                                                .foregroundStyle(Color.appAccentCool)
                                                .frame(width: 24)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("Evening Cutoff")
                                                    .font(.system(size: 15, weight: .medium))
                                                    .foregroundStyle(Color.appTextPrimary)
                                                Text("15 min before caffeine deadline")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(Color.appTextSecondary)
                                            }
                                        }
                                    }
                                    .tint(.appAccentCool)
                                    .padding(16)
                                    .background(Color.appBgCard)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.appBorder, lineWidth: 1)
                                    )
                                }
                            }

                            // Notification Frequency Picker
                            VStack(alignment: .leading, spacing: 8) {
                                Text("NOTIFICATION FREQUENCY")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.appTextMuted)
                                    .tracking(0.5)
                                    .padding(.top, 8)

                                VStack(spacing: 8) {
                                    ForEach(NotificationFrequency.allCases) { frequency in
                                        let isSelected = viewModel.settings.notificationFrequency == frequency

                                        Button {
                                            viewModel.selectNotificationFrequency(frequency)
                                        } label: {
                                            HStack(spacing: 12) {
                                                Image(systemName: frequency.icon)
                                                    .font(.system(size: 16))
                                                    .foregroundStyle(isSelected ? Color.appAccentCool : Color.appTextMuted)
                                                    .frame(width: 24)

                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(frequency.displayName)
                                                        .font(.system(size: 15, weight: .medium))
                                                        .foregroundStyle(Color.appTextPrimary)

                                                    Text(frequency.description)
                                                        .font(.system(size: 12))
                                                        .foregroundStyle(Color.appTextSecondary)
                                                        .multilineTextAlignment(.leading)
                                                }

                                                Spacer()

                                                if isSelected {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .font(.system(size: 20))
                                                        .foregroundStyle(Color.appAccentCool)
                                                } else {
                                                    Circle()
                                                        .stroke(Color.appBorder, lineWidth: 2)
                                                        .frame(width: 20, height: 20)
                                                }
                                            }
                                            .padding(16)
                                            .background(isSelected ? Color.appAccentCool.opacity(0.08) : Color.appBgCard)
                                            .clipShape(RoundedRectangle(cornerRadius: 16))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16)
                                                    .stroke(isSelected ? Color.appAccentCool : Color.appBorder, lineWidth: 1.5)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            // Permission warning
                            if !viewModel.settings.notificationManager.isAuthorized && viewModel.settings.notificationFrequency != .off {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Color.appAccentWarm)
                                    Text("Notifications are disabled in Settings. Please enable them to receive reminders.")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Color.appTextSecondary)
                                        .lineSpacing(3)
                                }
                                .padding(12)
                                .background(Color.appAccentWarm.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.appAccentWarm.opacity(0.15), lineWidth: 1)
                                )
                            }
                        }
                    }

                    // Caffeine delay
                    settingsSection(
                        icon: "cup.and.saucer.fill",
                        iconColor: .appCoffeeBrown,
                        title: "Morning Caffeine Delay",
                        description: "How long after waking should you wait before having caffeine?"
                    ) {
                        HStack(spacing: 12) {
                            ForEach([60, 90, 120], id: \.self) { option in
                                let isSelected = viewModel.settings.caffeineDelay == option
                                Button {
                                    viewModel.selectCaffeineDelay(option)
                                } label: {
                                    VStack(spacing: 2) {
                                        Text("\(option)")
                                            .font(.system(size: 28, weight: .light))
                                            .foregroundStyle(isSelected ? Color.appCoffeeBrown : Color.appTextSecondary)
                                        Text("MIN")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(isSelected ? Color.appCoffeeBrown : Color.appTextMuted)
                                            .tracking(0.5)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 20)
                                    .background(isSelected ? Color.appCoffeeBrown.opacity(0.08) : Color.appBgCard)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(isSelected ? Color.appCoffeeBrown : Color.appBorder, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Caffeine clearance
                    settingsSection(
                        icon: "timer",
                        iconColor: .appAccentWarm,
                        title: "Caffeine Half-Life",
                        description: "The general recommendation is 6 hours minimum, but many sleep experts suggest 8-10 hours for optimal sleep quality."
                    ) {
                        stepperCard(
                            value: viewModel.formatClearance(viewModel.settings.caffeineClearanceHours),
                            unit: "hours before bed",
                            onDecrease: { viewModel.decreaseClearanceHours() },
                            onIncrease: { viewModel.increaseClearanceHours() },
                            decreaseDisabled: !viewModel.canDecreaseClearance,
                            increaseDisabled: !viewModel.canIncreaseClearance
                        )
                    }
                }
                .padding(20)
            }
            .background(Color.appBg)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.appBg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func settingsSection<Content: View>(
        icon: String,
        iconColor: Color,
        title: String,
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(iconColor)
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
            }

            Text(description)
                .font(.system(size: 14))
                .foregroundStyle(Color.appTextSecondary)
                .lineSpacing(3)

            content()
        }
    }

    @ViewBuilder
    private func healthKitRestoreButton(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.pink)
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.pink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color.pink.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.pink.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func datePickerCard(date: Binding<Date>) -> some View {
        DatePicker(
            "",
            selection: date,
            displayedComponents: .hourAndMinute
        )
        .datePickerStyle(.wheel)
        .labelsHidden()
        .padding(16)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func stepperCard(
        value: String,
        unit: String,
        onDecrease: @escaping () -> Void,
        onIncrease: @escaping () -> Void,
        decreaseDisabled: Bool,
        increaseDisabled: Bool
    ) -> some View {
        HStack {
            Button {
                onDecrease()
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(decreaseDisabled ? Color.appTextMuted : Color.appTextSecondary)
                    .frame(width: 44, height: 44)
                    .background(Color.appSurface)
                    .clipShape(Circle())
                    .opacity(decreaseDisabled ? 0.35 : 1)
            }
            .disabled(decreaseDisabled)

            Spacer()

            VStack(spacing: -2) {
                Text(value)
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(Color.appTextPrimary)
                    .monospacedDigit()
                Text(unit)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.appTextMuted)
            }

            Spacer()

            Button {
                onIncrease()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(increaseDisabled ? Color.appTextMuted : Color.appTextSecondary)
                    .frame(width: 44, height: 44)
                    .background(Color.appSurface)
                    .clipShape(Circle())
                    .opacity(increaseDisabled ? 0.35 : 1)
            }
            .disabled(increaseDisabled)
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

#Preview {
    SettingsView(settings: AppSettings())
        .environment(AppSettings())
}
