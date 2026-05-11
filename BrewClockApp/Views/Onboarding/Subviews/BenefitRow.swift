import SwiftUI

struct BenefitRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(Color.pink)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                
                Text(description)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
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
    .padding()
    .background(Color.appBgCard)
}
