import SwiftUI
import HealthKit

struct HealthKitAuthorizationView: View {
    let settings: AppSettings
    let onComplete: (Bool) -> Void
    
    @State private var appeared = false
    @State private var isRequesting = false
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            
            VStack(spacing: 24) {
                // HealthKit Icon
                ZStack {
                    Circle()
                        .fill(Color.pink.opacity(0.1))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Circle()
                                .stroke(Color.pink.opacity(0.2), lineWidth: 1)
                        )
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.pink, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                
                VStack(spacing: 12) {
                    Text("Connect Apple Health")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(Color.appTextPrimary)
                    
                    Text("We'll automatically set your wake-up time and bedtime based on your sleep data.")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.appTextSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 8)
                }
                
                // Benefits list
                VStack(spacing: 16) {
                    benefitRow(icon: "clock.fill", title: "Auto-update daily", description: "No need to manually set times each day")
                    benefitRow(icon: "sparkles", title: "Accurate timing", description: "Based on your actual sleep schedule")
                    benefitRow(icon: "lock.fill", title: "Private & secure", description: "Your data never leaves your device")
                }
                .padding(.top, 8)
                
                // Buttons
                VStack(spacing: 12) {
                    Button {
                        requestAuthorization()
                    } label: {
                        HStack(spacing: 10) {
                            if isRequesting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 16))
                                Text("Connect Health")
                                    .font(.system(size: 17, weight: .semibold))
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [.pink, .red],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(isRequesting)
                    
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        settings.useHealthKitData = false
                        onComplete(false)
                    } label: {
                        Text("Set times manually instead")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.appTextSecondary)
                            .padding(.vertical, 12)
                    }
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 32)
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
    private func benefitRow(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appBgCard)
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(Color.appAccent)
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
    }
    
    private func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            // HealthKit not available on this device
            settings.useHealthKitData = false
            onComplete(false)
            return
        }
        
        isRequesting = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        
        Task {
            do {
                try await settings.healthKitManager.requestAuthorization()
                
                await MainActor.run {
                    settings.useHealthKitData = true
                    isRequesting = false
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    onComplete(true)
                }
            } catch {
                await MainActor.run {
                    settings.useHealthKitData = false
                    isRequesting = false
                    print("HealthKit authorization error: \(error.localizedDescription)")
                    onComplete(false)
                }
            }
        }
    }
}

#Preview {
    HealthKitAuthorizationView(settings: AppSettings()) { _ in }
}
