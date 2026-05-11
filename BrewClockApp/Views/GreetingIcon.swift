import SwiftUI

struct GreetingIcon: View {
    let icon: String
    
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.appAccent.opacity(0.1))
                .frame(width: 64, height: 64)
                .overlay(
                    Circle()
                        .stroke(Color.appAccent.opacity(0.15), lineWidth: 1)
                )
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(Color.appAccent)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        GreetingIcon(icon: "sun.horizon")
        GreetingIcon(icon: "sun.max.fill")
        GreetingIcon(icon: "moon.stars.fill")
    }
    .padding()
}
