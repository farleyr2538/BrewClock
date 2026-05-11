import SwiftUI

struct ContentView: View {

    @Environment(AppSettings.self) private var settings
    @State private var viewModel: ContentViewModel?

    var body: some View {
        Group {
            if let viewModel {
                contentBody(viewModel: viewModel)
            }
        }
        .onAppear {
            if viewModel == nil {
                viewModel = ContentViewModel(settings: settings)
            }
            viewModel?.handleInitialAppear()
        }
        .task {
            await viewModel?.loadInitialData()
        }
    }

    @ViewBuilder
    private func contentBody(viewModel: ContentViewModel) -> some View {
        @Bindable var viewModel = viewModel
        ZStack {

            if viewModel.showHealthKitAuth {
                HealthKitAuthorizationView(settings: settings) { authorized in
                    viewModel.handleHealthKitComplete(authorized: authorized)
                }
                .transition(.opacity.combined(with: .offset(y: -30)))
            } else if viewModel.showNotificationPermission {
                NotificationPermissionView(settings: settings) { granted in
                    viewModel.handleNotificationComplete(granted: granted)
                }
                .transition(.opacity.combined(with: .offset(y: -30)))
            } else if settings.shouldShowOnboarding {
                OnboardingView(settings: settings) {
                    viewModel.handleOnboardingComplete()
                }
                .transition(.opacity)
            } else if settings.needsDailyWakeTime {
                WakeTimePromptView(settings: settings) { wakeH, wakeM, bedH, bedM in
                    viewModel.handleWakeTimeConfirm(wakeH: wakeH, wakeM: wakeM, bedH: bedH, bedM: bedM)
                }
                .transition(.opacity.combined(with: .offset(y: -30)))
            } else {
                TabView(selection: $viewModel.selectedTab) {
                    MorningTab(settings: settings, showSettings: $viewModel.showSettings)
                        .tabItem {
                            Image(systemName: "sun.horizon")
                            Text("Morning")
                        }
                        .tag(0)

                    AfternoonTab(settings: settings, showSettings: $viewModel.showSettings)
                        .tabItem {
                            Image(systemName: "moon")
                            Text("Evening")
                        }
                        .tag(1)
                }
                .tint(Color.appAccent)
                .preferredColorScheme(viewModel.selectedTab == 0 ? .light : .dark)
                .transition(.opacity.combined(with: .offset(y: 40)))
            }
        }
        .animation(.easeInOut(duration: 0.5), value: settings.shouldShowOnboarding)
        .animation(.easeInOut(duration: 0.5), value: viewModel.showHealthKitAuth)
        .animation(.easeInOut(duration: 0.5), value: viewModel.showNotificationPermission)
        .animation(.easeInOut(duration: 0.5), value: settings.needsDailyWakeTime)
        .sheet(isPresented: $viewModel.showSettings) {
            SettingsView(settings: settings)
                .environment(settings)
                .presentationDragIndicator(.hidden)
        }
    }
}

#Preview("Main App") {
    ContentView()
        .environment(AppSettings())
}

#Preview("First Launch - HealthKit Auth") {
    let settings = AppSettings()
    settings.hasSeenHealthKitPrompt = false
    settings.lastDailyWakeDate = ""

    return ContentView()
        .environment(settings)
}

#Preview("Daily Wake Time Prompt") {
    let settings = AppSettings()
    settings.hasSeenHealthKitPrompt = true
    settings.lastDailyWakeDate = ""

    return ContentView()
        .environment(settings)
}

#Preview("Notification Permission Prompt") {
    let settings = AppSettings()
    settings.hasSeenHealthKitPrompt = true
    settings.hasSeenNotificationPrompt = false
    settings.lastDailyWakeDate = ""

    return ContentView()
        .environment(settings)
}
