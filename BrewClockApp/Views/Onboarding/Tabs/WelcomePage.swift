import SwiftUI

struct WelcomePage: View {
    let onNext: () -> Void
    @State private var appeared = false
    
    var body: some View {
        VStack(spacing: 0) {
            
            Spacer(minLength: 40)
            
            // Icon
            ZStack {
                Circle()
                    .fill(Color.appAccent.opacity(0.12))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(Color.appAccent)
            }
            .scaleEffect(appeared ? 1 : 0.8)
            .padding(.bottom, 32)
            
            VStack(spacing: 12) {
                Text("Welcome to\nCaffeine Timing")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                    .multilineTextAlignment(.center)
                
                Text("Optimize your coffee for better energy")
                    .font(.system(size: 17))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, 40)
            
            VStack(spacing: 16) {
                FeatureRow(
                    icon: "clock.fill",
                    title: "Smart Timing",
                    description: "Get personalized caffeine timing based on your wake-up time"
                )
                
                FeatureRow(
                    icon: "brain.head.profile",
                    title: "Science-Based",
                    description: "Based on neuroscience research about adenosine and caffeine"
                )
                
                FeatureRow(
                    icon: "bell.badge.fill",
                    title: "Daily Reminders",
                    description: "Never miss your optimal coffee window"
                )
            }
            .padding(.horizontal, 20)
            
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

// Helper view for feature rows
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(Color.appAccent)
                .frame(width: 40, height: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                
                Text(description)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer(minLength: 0)
        }
    }
}

#Preview("Welcome Page") {
    WelcomePage(onNext: {})
}
