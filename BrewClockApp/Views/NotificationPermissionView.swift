import SwiftUI

struct NotificationPermissionView: View {
    let settings: AppSettings
    let onComplete: (Bool) -> Void
    
    @State private var appeared = false
    @State private var isRequesting = false
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            
            VStack(spacing: 20) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.appAccentCool.opacity(0.1))
                        .frame(width: 64, height: 64)
                        .overlay(
                            Circle()
                                .stroke(Color.appAccentCool.opacity(0.15), lineWidth: 1)
                        )
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Color.appAccentCool)
                }
                
                Text("Stay on track")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(Color.appTextPrimary)
                
                Text("Get notified when it's time for coffee")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                
                VStack(spacing: 12) {
                    notificationFeature(
                        icon: "sun.max.fill",
                        title: "First coffee",
                        description: "When your cortisol dips and it's optimal to drink"
                    )
                    
                    notificationFeature(
                        icon: "moon.fill",
                        title: "Last call",
                        description: "Your final chance before the cutoff time"
                    )
                }
                .padding(.top, 8)
                
                VStack(spacing: 12) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        requestNotifications()
                    } label: {
                        HStack(spacing: 10) {
                            if isRequesting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 16))
                                Text("Enable notifications")
                                    .font(.system(size: 17, weight: .semibold))
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.appAccentCool)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(isRequesting)
                    
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onComplete(false)
                    } label: {
                        Text("Not now")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.appTextSecondary)
                            .padding(.vertical, 12)
                    }
                }
                .padding(.top, 12)
            }
            .padding(.horizontal, 24)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 30)
            
            Spacer()
        }
        .background(Color.appBg)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appeared = true
            }
        }
    }
    
    @ViewBuilder
    private func notificationFeature(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.appBgCard)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(Color.appAccentCool)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text(description)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextSecondary)
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }
    
    private func requestNotifications() {
        isRequesting = true
        
        Task {
            do {
                let granted = try await settings.notificationManager.requestAuthorization()
                
                await MainActor.run {
                    isRequesting = false
                    
                    if granted {
                        // Enable both notifications by default
                        settings.notifyFirstCoffee = true
                        settings.notifyLastCoffee = true
                        
                        // Schedule them immediately
                        Task {
                            await settings.scheduleNotifications()
                        }
                        
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    }
                    
                    onComplete(granted)
                }
            } catch {
                await MainActor.run {
                    isRequesting = false
                    print("Notification authorization error: \(error)")
                    onComplete(false)
                }
            }
        }
    }
}

#Preview("Notification Permission") {
    let settings = AppSettings()
    
    return NotificationPermissionView(settings: settings) { granted in
        print("Notifications granted: \(granted)")
    }
    .environment(settings)
}
