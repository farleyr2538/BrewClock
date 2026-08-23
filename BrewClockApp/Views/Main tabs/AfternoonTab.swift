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
                    AfternoonCombinedStatusCard(viewModel: viewModel)
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                    
                    // Notification toggle
                    AfternoonNotificationToggle(viewModel: viewModel)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                    
                    // Info chips
                    HStack(spacing: 10) {
                        AfternoonInfoChip(label: "HALF-LIFE", value: "\(viewModel.formattedClearanceHours)h", tappable: true) {
                            viewModel.showCutoffHoursPopup()
                        }
                        AfternoonInfoChip(label: "CUTOFF TIME", value: viewModel.formattedLatestDrinkTime)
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
            AfternoonPopupSheet(viewModel: viewModel)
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
