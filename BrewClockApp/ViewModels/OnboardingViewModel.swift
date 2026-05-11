import SwiftUI

@Observable
final class OnboardingViewModel {
    let settings: AppSettings
    var currentPageIndex = 0
    var appeared = false

    init(settings: AppSettings) {
        self.settings = settings
    }

    // MARK: - Page Info

    struct PageInfo {
        var pageIndex: Int
        var numberOfButtons: Int
        var primaryButtonText: String
        var secondaryButtonText: String?
        var buttonColor: Color
        var askingForHealthKit: Bool = false
        var askingForNotifications: Bool = false
    }

    enum Pages: Int, CaseIterable {
        case welcome = 0, science, healthKit, notifications

        var info: OnboardingViewModel.PageInfo {
            switch self {
            case .welcome:
                return PageInfo(
                    pageIndex: 0,
                    numberOfButtons: 1,
                    primaryButtonText: "Next",
                    buttonColor: Color.appAccent
                )
            case .science:
                return PageInfo(
                    pageIndex: 1,
                    numberOfButtons: 1,
                    primaryButtonText: "Got it",
                    buttonColor: Color.blue
                )
            case .healthKit:
                return PageInfo(
                    pageIndex: 2,
                    numberOfButtons: 2,
                    primaryButtonText: "Enable HealthKit",
                    secondaryButtonText: "No thanks",
                    buttonColor: Color.pink,
                    askingForHealthKit: true
                )
            case .notifications:
                return PageInfo(
                    pageIndex: 3, numberOfButtons: 2,
                    primaryButtonText: "Enable Notifications",
                    secondaryButtonText: "No thanks",
                    buttonColor: Color.orange,
                    askingForNotifications: true
                )
            }
        }
    }

    var currentPageInfo: PageInfo? {
        Pages(rawValue: currentPageIndex)?.info
    }

    // MARK: - Actions

    func handlePrimaryButtonTap(onComplete: @escaping () -> Void) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        guard let pageInfo = currentPageInfo else { return }

        if pageInfo.askingForHealthKit {
            Task {
                do {
                    try await settings.healthKitManager.requestAuthorization()
                    await MainActor.run {
                        settings.useHealthKitData = true
                    }
                } catch {
                    print("HealthKit authorization failed: \(error)")
                }
                await MainActor.run {
                    advanceToNextPage()
                }
            }
        } else if pageInfo.askingForNotifications {
            Task {
                do {
                    let granted = try await settings.notificationManager.requestAuthorization()
                    if granted {
                        await MainActor.run {
                            settings.notificationFrequency = .appOpenOnly
                        }
                    }
                } catch {
                    print("Notification authorization failed: \(error)")
                }
                await MainActor.run {
                    onComplete()
                }
            }
        } else {
            advanceToNextPage()
        }
    }

    func handleSecondaryButtonTap(onComplete: @escaping () -> Void) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard let pageInfo = currentPageInfo else { return }

        if pageInfo.askingForNotifications {
            onComplete()
        } else {
            advanceToNextPage()
        }
    }

    func advanceToNextPage() {
        withAnimation {
            if currentPageIndex < Pages.allCases.count - 1 {
                currentPageIndex += 1
            }
        }
    }

    func goBack() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation {
            currentPageIndex -= 1
        }
    }

    func onAppear() {
        withAnimation(.easeOut(duration: 0.5)) {
            appeared = true
        }
    }
}
