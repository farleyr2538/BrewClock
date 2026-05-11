import SwiftUI

struct NotificationOnboardingPage: View {
    let settings: AppSettings
    let onComplete: () -> Void
    
    @State private var appeared = false
    @State private var selectedFrequency: NotificationFrequency
    @State private var notifyMorning = true
    @State private var notifyEvening = false
    
    init(settings: AppSettings, onComplete: @escaping () -> Void) {
        self.settings = settings
        self.onComplete = onComplete
        
        // Default to app-open-only
        _selectedFrequency = State(initialValue: .appOpenOnly)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.appAccentCool.opacity(0.12))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(Color.appAccentCool)
                }
                .scaleEffect(appeared ? 1 : 0.8)
                .padding(.top, 40)
                .padding(.bottom, 32)
                
                VStack(spacing: 12) {
                    Text("Stay on Track")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                        .multilineTextAlignment(.center)
                    
                    Text("Get reminders for optimal coffee timing")
                        .font(.system(size: 17))
                        .foregroundStyle(Color.appTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, 32)
                
                // Notification options
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("NOTIFICATION FREQUENCY")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.appTextMuted)
                            .tracking(0.5)
                        
                        VStack(spacing: 8) {
                            
                            NotificationOptionButton(
                                frequency: .appOpenOnly,
                                isSelected: selectedFrequency == .appOpenOnly,
                                isDisabled: false,
                                onSelect: { selectedFrequency = .appOpenOnly }
                            )
                            
                            NotificationOptionButton(
                                frequency: .off,
                                isSelected: selectedFrequency == .off,
                                isDisabled: false,
                                onSelect: { selectedFrequency = .off }
                            )
                        }
                    }
                    
                    // Notification types (only show if not "off")
                    if selectedFrequency != .off {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("NOTIFICATION TYPES")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.appTextMuted)
                                .tracking(0.5)
                            
                            VStack(spacing: 8) {
                                NotificationTypeToggle(
                                    icon: "cup.and.saucer.fill",
                                    title: "Morning Coffee",
                                    description: "When cortisol dips",
                                    color: .appCoffeeGreen,
                                    isOn: $notifyMorning
                                )
                                
                                NotificationTypeToggle(
                                    icon: "moon.fill",
                                    title: "Evening Cutoff",
                                    description: "15 min before deadline",
                                    color: .appAccentCool,
                                    isOn: $notifyEvening
                                )
                            }
                        }
                    }
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 15)
                .background(Color.appBgCard)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
                .padding(.bottom, 40)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                appeared = true
            }
        }
        .onChange(of: selectedFrequency) { _, newValue in
            settings.notificationFrequency = newValue
        }
        .onChange(of: notifyMorning) { _, newValue in
            settings.notifyFirstCoffee = newValue
        }
        .onChange(of: notifyEvening) { _, newValue in
            settings.notifyLastCoffee = newValue
        }
    }
}

#Preview("Notification Page") {
    NotificationOnboardingPage(
        settings: AppSettings(),
        onComplete: {}
    )
}
