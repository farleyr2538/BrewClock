import SwiftUI

struct MorningTab: View {

    @Binding var showSettings: Bool
    @State private var viewModel: MorningTabViewModel

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(settings: AppSettings, showSettings: Binding<Bool>) {
        self._showSettings = showSettings
        self._viewModel = State(initialValue: MorningTabViewModel(settings: settings))
    }

    var body: some View {

        VStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button {
                        showSettings = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sun.max.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.appAccent)
                            Text("Woke at \(viewModel.formattedWakeTime)")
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
                
                // Cortisol percentage
                if viewModel.shouldShowMorningGraph {
                    VStack(spacing: -4) {
                        Text("\(viewModel.cortisolPercent)%")
                            .font(.system(size: 52, weight: .semibold))
                            .foregroundStyle(viewModel.cortisolColor)
                            .monospacedDigit()
                        
                        Text("CORTISOL LEVEL")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                            .tracking(2)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    
                    // Graph card
                    VStack {
                        MorningChartView(
                            wakeTime: viewModel.settings.wakeTimeDate,
                            caffeineTime: viewModel.settings.caffeineTimeDate,
                            currentTime: viewModel.now
                        )
                        .padding(.top, 40)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(Color.appBgCard)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal, 20)
                    
                    // Legend
                    HStack(spacing: 16) {
                        ChartLegendItem(color: .white, label: "Now", isDot: true)
                        ChartLegendItem(color: .appCoffeeGreen, label: "Caffeine OK zone", isDot: false)
                        ChartLegendItem(color: .appAccent, label: "Cortisol", isDot: false)
                    }
                    .padding(.top, 12)
                } else {
                    // Show coffee cup when graph is no longer relevant
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.appCoffeeGreen.opacity(0.15))
                                .frame(width: 120, height: 120)
                            
                            Circle()
                                .fill(Color.appCoffeeGreen)
                                .frame(width: 90, height: 90)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: 50, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        
                        Text("Cortisol window passed")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                        
                        Text("Your morning cortisol has settled.\nDrink coffee freely throughout the day.")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                    .padding(.horizontal, 20)
                    .background(Color.appBgCard)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                
                // Status card
                CaffeineStatusCard(
                    canDrinkCoffee: viewModel.canDrinkCoffee,
                    timeUntilCoffee: viewModel.msUntilCoffee,
                    caffeineTime: viewModel.settings.caffeineTimeDate
                )
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 20)
                
                Spacer()
            }
            .frame(maxWidth: 600)
        }
        .frame(maxWidth: .infinity)
        .background(Color.appBg)
        .onReceive(timer) { _ in
            viewModel.tick()
        }
    }
}

#Preview("Morning Tab - Waiting for Caffeine") {
    let settings = AppSettings()
    settings.wakeHour = Calendar.current.component(.hour, from: Date().addingTimeInterval(-30 * 60))
    settings.wakeMinute = Calendar.current.component(.minute, from: Date().addingTimeInterval(-30 * 60))

    return MorningTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}

#Preview("Morning Tab - Caffeine Ready") {
    let settings = AppSettings()
    settings.wakeHour = Calendar.current.component(.hour, from: Date().addingTimeInterval(-120 * 60))
    settings.wakeMinute = Calendar.current.component(.minute, from: Date().addingTimeInterval(-120 * 60))

    return MorningTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}

#Preview("Morning Tab - Just Woke Up") {
    let settings = AppSettings()
    settings.wakeHour = Calendar.current.component(.hour, from: Date().addingTimeInterval(-5 * 60))
    settings.wakeMinute = Calendar.current.component(.minute, from: Date().addingTimeInterval(-5 * 60))

    return MorningTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}

#Preview("Morning Tab - Cortisol Window Passed") {
    let settings = AppSettings()
    settings.wakeHour = Calendar.current.component(.hour, from: Date().addingTimeInterval(-7 * 60 * 60))
    settings.wakeMinute = Calendar.current.component(.minute, from: Date().addingTimeInterval(-7 * 60 * 60))

    return MorningTab(settings: settings, showSettings: .constant(false))
        .environment(settings)
}
