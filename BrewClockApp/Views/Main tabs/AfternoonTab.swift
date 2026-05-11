import SwiftUI

struct AfternoonTab: View {
    @Binding var showSettings: Bool
    @State private var viewModel: AfternoonTabViewModel

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    init(settings: AppSettings, showSettings: Binding<Bool>) {
        self._showSettings = showSettings
        self._viewModel = State(initialValue: AfternoonTabViewModel(settings: settings))
    }

    var body: some View {
        ScrollView {
            VStack {
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Button {
                            showSettings = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "moon.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.appAccentCool)
                                Text("Bed at \(viewModel.formattedBedtime)")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color.appTextSecondary)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        Spacer()
                        
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                .font(.system(size: 16))
                                .foregroundStyle(Color.appTextSecondary)
                                .frame(width: 40, height: 40)
                                .background(Color.appBgCard)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    
                    // Hero section
                    VStack(spacing: -2) {
                        if viewModel.canStillDrink {
                            Text(viewModel.formattedLatestDrinkTime)
                                .font(.system(size: 44))
                                .foregroundStyle(Color.appCoffeeGreen)
                        } else {
                            Text("Too late")
                                .font(.system(size: 44))
                                .foregroundStyle(Color.appAccentWarm)
                        }
                        
                        Text(viewModel.canStillDrink ? "LATEST YOU CAN HAVE COFFEE" : "CAFFEINE CUTOFF HAS PASSED")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                            .tracking(2)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    
                    // Graph card
                    VStack(alignment: .leading, spacing: 8) {
                        Text("CAFFEINE HALF-LIFE")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                            .tracking(1)
                            .padding(.horizontal, 16)
                        
                        AfternoonChartView(
                            bedtime: viewModel.settings.bedtimeDate,
                            caffeineMg: viewModel.settings.caffeineMg,
                            clearanceHours: viewModel.settings.caffeineClearanceHours
                        )
                        .padding(.horizontal, 8)
                    }
                    .padding(.vertical, 16)
                    .background(Color.appBgCard)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
                    .padding(.horizontal, 20)
                    
                    // Legend
                    HStack(spacing: 16) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.appCoffeeBrown)
                                .frame(width: 7, height: 7)
                            Text("Caffeine %")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.appTextMuted)
                        }
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.appCoffeeGreen.opacity(0.6))
                                .frame(width: 14, height: 2.5)
                            Text("50% half-life")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.appTextMuted)
                        }
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 1)
                                .fill(Color.appAccentCool.opacity(0.6))
                                .frame(width: 14, height: 2)
                            Text("Bedtime")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.appTextMuted)
                        }
                    }
                    .padding(.top, 12)
                    
                    // Combined status and caffeine info card
                    combinedStatusCard
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                    
                    // Notification toggle
                    notificationToggle
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                    
                    // Info chips
                    HStack(spacing: 10) {
                        infoChip(label: "HALF-LIFE", value: "\(viewModel.formattedClearanceHours)h", tappable: true) {
                            viewModel.showCutoffHoursPopup()
                        }
                        infoChip(label: "CUTOFF TIME", value: viewModel.formattedLatestDrinkTime, tappable: false)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }
                .frame(maxWidth: 600)
            }
            .frame(maxWidth: .infinity)
        }
        .background(Color.appBg)
        .onReceive(timer) { _ in
            viewModel.tick()
        }
        .sheet(item: $viewModel.editingPopup) { popup in
            popupSheet(for: popup)
                .presentationDetents([.height(300)])
                .presentationDragIndicator(.visible)
                .task {
                    viewModel.initializePopupValue()
                }
                .onDisappear {
                    viewModel.resetPopupValue()
                }
        }
    }

    @ViewBuilder
    private var combinedStatusCard: some View {
        let status = viewModel.healthStatus

        VStack(spacing: 16) {
            // Top section: Main status with icon
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(status.bgColor)
                        .frame(width: 52, height: 52)
                    Image(systemName: viewModel.canStillDrink ? "cup.and.saucer.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(status.color)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.canStillDrink ? "You can still have caffeine" : "Skip the caffeine")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(status.color)

                    if viewModel.canStillDrink {
                        Text(viewModel.cutoffTimeText)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                    } else {
                        Text("Won't reach half-life by bedtime")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }

                Spacer()
            }

            // Divider
            Rectangle()
                .fill(Color.appBorder)
                .frame(height: 1)

            // Bottom section: Detailed caffeine prediction
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Text("If you have a coffee now")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                    Spacer()
                }

                HStack(spacing: 12) {
                    VStack(spacing: 1) {
                        Text("\(Int(viewModel.percentageAtBedtime * 100))%")
                            .font(.system(size: 24, weight: .light))
                            .foregroundStyle(status.color)
                        Text("AT BEDTIME")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                            .tracking(0.5)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(status.bgColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(status.label)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(status.color)
                        Text(status.description)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.appTextSecondary)
                            .lineSpacing(3)
                    }

                    Spacer()
                }
            }
        }
        .padding(20)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(status.color.opacity(0.2), lineWidth: 1.5)
        )
    }

    @ViewBuilder
    private var notificationToggle: some View {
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

    @ViewBuilder
    private func infoChip(label: String, value: String, tappable: Bool, action: (() -> Void)? = nil) -> some View {
        if tappable, let action = action {
            Button(action: action) {
                chipContent(label: label, value: value)
            }
            .buttonStyle(.plain)
        } else {
            chipContent(label: label, value: value)
        }
    }

    @ViewBuilder
    private func chipContent(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.appTextMuted)
                .tracking(0.5)
            Text(value)
                .font(.system(size: 16, weight: .light))
                .foregroundStyle(Color.appTextPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func popupSheet(for popup: AfternoonTabViewModel.PopupType) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("Caffeine half-life")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Spacer()
                Button {
                    viewModel.dismissPopup()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                        .frame(width: 32, height: 32)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Text("The half-life is how long it takes for caffeine to drop to 50%. Most people: 5-7 hours. Adjust based on your metabolism.")
                .font(.system(size: 13))
                .foregroundStyle(Color.appTextSecondary)
                .lineSpacing(3)
                .padding(.horizontal, 24)
                .padding(.top, 8)

            // Stepper
            HStack(spacing: 16) {
                Button {
                    viewModel.adjustPopupValue(delta: -1)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }

                VStack(spacing: 2) {
                    Text(viewModel.displayedTempValue)
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                        .monospacedDigit()
                    Text("hours")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.appTextMuted)
                }
                .frame(minWidth: 80)

                Button {
                    viewModel.adjustPopupValue(delta: 1)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }
            }
            .padding(.top, 20)

            Button {
                viewModel.savePopupValue()
            } label: {
                Text("Save")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.appAccentCool)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)

            Spacer()
        }
        .background(Color.appBgCard)
    }
}

#Preview("Afternoon Tab - Can Still Drink") {
    let settings = AppSettings()
    settings.bedtimeHour = 22
    settings.bedtimeMinute = 0
    settings.caffeineClearanceHours = 6.0

    return AfternoonTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}

#Preview("Afternoon Tab - Past Cutoff") {
    let settings = AppSettings()
    settings.bedtimeHour = 22
    settings.bedtimeMinute = 0
    settings.caffeineClearanceHours = 6.0

    return AfternoonTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}

#Preview("Afternoon Tab - High Caffeine Impact") {
    let settings = AppSettings()
    settings.bedtimeHour = 21
    settings.bedtimeMinute = 0
    settings.caffeineClearanceHours = 8.0

    return AfternoonTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}
