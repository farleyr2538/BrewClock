import SwiftUI

struct WakeTimePromptView: View {
    let onConfirm: (Int, Int, Int, Int) -> Void
    @State private var viewModel: WakeTimePromptViewModel
    @State private var appeared = false

    init(settings: AppSettings, onConfirm: @escaping (Int, Int, Int, Int) -> Void) {
        self.onConfirm = onConfirm
        self._viewModel = State(initialValue: WakeTimePromptViewModel(settings: settings))
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            // Icon
            GreetingIcon(icon: viewModel.greetingIcon)

            Text(viewModel.greeting)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(Color.appTextPrimary)

            Text("Set up your day")
                .font(.system(size: 15))
                .foregroundStyle(Color.appTextSecondary)

            Spacer()

            // Data source info box
            if viewModel.healthKitDataFetched {
                DataSourceInfoBox(dataSource: viewModel.dataSource)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }

            // Time pickers at bottom for easier reach
            VStack(spacing: 0) {
                TimePickerRow(label: "WOKE UP AT", time: $viewModel.wakeTime)

                Divider()
                    .background(Color.appBorder)
                    .padding(.horizontal, 20)

                TimePickerRow(label: "BEDTIME", time: $viewModel.bedTime)
            }
            .background(Color.appTextPrimary.opacity(0.03))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.appBorder.opacity(0.3), lineWidth: 1)
            )

            Button {
                let times = viewModel.confirm()
                onConfirm(times.wakeH, times.wakeM, times.bedH, times.bedM)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 16))
                    Text("Start my day")
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(Color.appBg)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.appAccent)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 40)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 30)
        .background(Color.appBg)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appeared = true
            }
        }
        .task {
            await viewModel.fetchHealthKitData()
        }
    }
}

#Preview("Wake Time Prompt") {
    let settings = AppSettings()

    return WakeTimePromptView(settings: settings) { wakeH, wakeM, bedH, bedM in
        print("Wake: \(wakeH):\(wakeM), Bed: \(bedH):\(bedM)")
    }
    .environment(settings)
}

#Preview("Morning Greeting") {
    let settings = AppSettings()
    settings.wakeHour = 6
    settings.wakeMinute = 30
    settings.bedtimeHour = 22
    settings.bedtimeMinute = 0

    return WakeTimePromptView(settings: settings) { wakeH, wakeM, bedH, bedM in
        print("Wake: \(wakeH):\(wakeM), Bed: \(bedH):\(bedM)")
    }
    .environment(settings)
}

#Preview("Afternoon Greeting") {
    let settings = AppSettings()
    settings.wakeHour = 7
    settings.wakeMinute = 0
    settings.bedtimeHour = 22
    settings.bedtimeMinute = 0

    return WakeTimePromptView(settings: settings) { wakeH, wakeM, bedH, bedM in
        print("Wake: \(wakeH):\(wakeM), Bed: \(bedH):\(bedM)")
    }
    .environment(settings)
}
