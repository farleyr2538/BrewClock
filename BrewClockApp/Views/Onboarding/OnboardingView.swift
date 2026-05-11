import SwiftUI

struct OnboardingView: View {
    
    let onComplete: () -> Void
    @State private var viewModel: OnboardingViewModel

    init(settings: AppSettings, onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
        self._viewModel = State(initialValue: OnboardingViewModel(settings: settings))
    }

    var body: some View {

        ZStack {

            Color.appBg.ignoresSafeArea()

            VStack(spacing: 0) {

                TabView(selection: $viewModel.currentPageIndex) {

                    // Page 1: Welcome & Premise
                    WelcomePage(onNext: {
                        viewModel.advanceToNextPage()
                    })
                    .tag(0)

                    // Page 2: The Science
                    SciencePage(onNext: {
                        viewModel.advanceToNextPage()
                    })
                    .tag(1)

                    // Page 3: HealthKit
                    HealthKitOnboardingPage(
                        settings: viewModel.settings,
                        onNext: {
                            viewModel.advanceToNextPage()
                        }
                    )
                    .tag(2)

                    // Page 4: Notifications
                    NotificationOnboardingPage(
                        settings: viewModel.settings,
                        onComplete: {
                            onComplete()
                        }
                    )
                    .tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea()
                .gesture(
                    DragGesture()
                        .onChanged { _ in }
                        .onEnded { _ in }
                )

                Spacer(minLength: 0)

                VStack(spacing: 8) {

                    // Primary button
                    Button {
                        viewModel.handlePrimaryButtonTap(onComplete: onComplete)
                    } label: {
                        HStack(spacing: 10) {
                            Text(viewModel.currentPageInfo?.primaryButtonText ?? "Continue")
                                .font(.system(size: 17, weight: .semibold))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(Color.appBg)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(viewModel.currentPageInfo?.buttonColor ?? Color.appAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    // Secondary button or spacer to maintain consistent positioning
                    if let secondaryText = viewModel.currentPageInfo?.secondaryButtonText {
                        Button {
                            viewModel.handleSecondaryButtonTap(onComplete: onComplete)
                        } label: {
                            Text(secondaryText)
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(Color.primary.opacity(0.6))
                                .frame(maxWidth: .infinity)
                                .padding(.top, 16)
                        }
                    } else {
                        // Invisible spacer to maintain button height
                        EmptyView()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .overlay(alignment: .topLeading) {
                Button {
                    viewModel.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color.appBgCard)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }

            // Floating back button (only show after first page)
            if viewModel.currentPageIndex > 0 {
                VStack {
                    HStack {
                        

                        Spacer()
                    }
                    

                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }

        }
        .opacity(viewModel.appeared ? 1 : 0)
        .onAppear {
            viewModel.onAppear()
        }
    }
}

// MARK: - Previews

#Preview("Full Onboarding") {
    OnboardingView(
        settings: AppSettings(),
        onComplete: {}
    )
}
