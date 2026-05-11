import SwiftUI

struct HealthKitOnboardingPage: View {
    let settings: AppSettings
    let onNext: () -> Void
    
    @State private var appeared = false
    
    var body: some View {
        VStack(spacing: 0) {
            
            Spacer(minLength: 40)
            
            // Icon
            ZStack {
                Circle()
                    .fill(Color.pink.opacity(0.12))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(Color.pink)
            }
            .scaleEffect(appeared ? 1 : 0.8)
            .padding(.bottom, 32)
            
            VStack(spacing: 12) {
                Text("Connect Apple Health")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                    .multilineTextAlignment(.center)
                
                Text("Automatically sync your sleep schedule")
                    .font(.system(size: 17))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, 32)
            
            // Benefits
            VStack(alignment: .leading, spacing: 20) {
                BenefitRow(
                    icon: "clock.fill",
                    title: "Automatic Updates",
                    description: "Your wake time updates based on your actual sleep"
                )
                
                BenefitRow(
                    icon: "bell.badge.fill",
                    title: "Smart Notifications",
                    description: "Get timely reminders even without opening the app"
                )
                
                BenefitRow(
                    icon: "lock.fill",
                    title: "Privacy First",
                    description: "Your data stays on your device, always"
                )
            }
            .padding(20)
            .background(Color.appBgCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.appBorder, lineWidth: 1)
            )
            
            Spacer(minLength: 40)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 20)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                appeared = true
            }
        }
    }
}

#Preview("HealthKit Page") {
    HealthKitOnboardingPage(
        settings: AppSettings(),
        onNext: {}
    )
}
