import SwiftUI

struct NotificationOptionButton: View {
    
    let frequency: NotificationFrequency
    let isSelected: Bool
    let isDisabled: Bool
    let onSelect: () -> Void
    
    var body: some View {
        
        Button {
            guard !isDisabled else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onSelect()
            
        } label: {
            
            HStack(spacing: 12) {
                Image(systemName: frequency.icon)
                    .font(.system(size: 16))
                    .foregroundStyle(isSelected ? Color.appAccentCool : Color.appTextMuted)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(frequency.displayName)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(isDisabled ? Color.appTextMuted : Color.appTextPrimary)
                    }
                    
                    Text(frequency.description)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextSecondary)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.appAccentCool)
                } else {
                    Circle()
                        .stroke(Color.appBorder, lineWidth: 2)
                        .frame(width: 20, height: 20)
                }
            }
            .padding(12)
            .background(isSelected ? Color.appAccentCool.opacity(0.08) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.appAccentCool : Color.appBorder, lineWidth: 1)
            )
            .opacity(isDisabled ? 0.5 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }
}

#Preview {
    VStack(spacing: 12) {
        NotificationOptionButton(
            frequency: .appOpenOnly,
            isSelected: true,
            isDisabled: false,
            onSelect: {}
        )
        
        NotificationOptionButton(
            frequency: .off,
            isSelected: false,
            isDisabled: false,
            onSelect: {}
        )
    }
    .padding()
    .background(Color.appBg)
}
