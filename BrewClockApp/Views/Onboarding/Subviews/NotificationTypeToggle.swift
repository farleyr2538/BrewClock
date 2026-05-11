import SwiftUI

struct NotificationTypeToggle: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    @Binding var isOn: Bool
    
    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(color)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(description)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
        }
        .tint(color)
        .padding(12)
        .background(Color.appBg)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }
}

#Preview {
    @Previewable @State var morningEnabled = true
    @Previewable @State var eveningEnabled = false
    
    VStack(spacing: 12) {
        NotificationTypeToggle(
            icon: "cup.and.saucer.fill",
            title: "Morning Coffee",
            description: "When cortisol dips",
            color: .appCoffeeGreen,
            isOn: $morningEnabled
        )
        
        NotificationTypeToggle(
            icon: "moon.fill",
            title: "Evening Cutoff",
            description: "15 min before deadline",
            color: .appAccentCool,
            isOn: $eveningEnabled
        )
    }
    .padding()
    .background(Color.appBgCard)
}
