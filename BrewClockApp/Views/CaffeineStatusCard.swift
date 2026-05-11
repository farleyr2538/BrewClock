import SwiftUI

struct CaffeineStatusCard: View {
    let canDrinkCoffee: Bool
    let timeUntilCoffee: TimeInterval
    let caffeineTime: Date
    
    private var waitMessage: String {
        
        let minutesLeft = timeUntilCoffee / 60
        
        if minutesLeft < 2 {
            return "Start grinding those beans!"
        } else if minutesLeft < 5 {
            return "Just a few more minutes!"
        } else if minutesLeft < 20 {
            return "Not long now!"
        } else if minutesLeft < 40 {
            return "Keep waiting..."
        } else {
            return "Hold off on caffeine"
        }
    }
    
    var body: some View {
        if canDrinkCoffee {
            readyForCaffeineCard
        } else {
            waitingForCaffeineCard
        }
    }
    
    private var readyForCaffeineCard: some View {
        
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appCoffeeGreen.opacity(0.12))
                    .frame(width: 52, height: 52)
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Color.appCoffeeGreen)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("You're clear for caffeine")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.appCoffeeGreen)
                Text("Cortisol has settled — enjoy your coffee")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextSecondary)
            }
            
            Spacer()
        }
        .padding(20)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }
    
    private var waitingForCaffeineCard: some View {
        
        
        
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appAccent.opacity(0.12))
                    .frame(width: 52, height: 52)
                Image(systemName: "clock.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Color.appAccent)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(waitMessage)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
                
                let countdown = formatCountdown(timeUntilCoffee)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(countdown.hours)
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                        .monospacedDigit()
                    Text(":")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(countdown.minutes)
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                        .monospacedDigit()
                    Text(":")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(countdown.seconds)
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                        .monospacedDigit()
                }
                
                Text("until \(formatTime(caffeineTime))")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.appTextMuted)
            }
            
            Spacer()
        }
        .padding(20)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }
    
    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
    
    private func formatCountdown(_ interval: TimeInterval) -> (hours: String, minutes: String, seconds: String) {
        if interval <= 0 { return ("0", "00", "00") }
        let total = Int(interval)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return (String(h), String(format: "%02d", m), String(format: "%02d", s))
    }
}

#Preview("Ready for Caffeine") {
    CaffeineStatusCard(
        canDrinkCoffee: true,
        timeUntilCoffee: 0,
        caffeineTime: Date()
    )
    .padding()
    .background(Color.appBg)
}

#Preview("So close! (<5 min)") {
    CaffeineStatusCard(
        canDrinkCoffee: false,
        timeUntilCoffee: 3 * 60 + 25, // 3 minutes 25 seconds
        caffeineTime: Date().addingTimeInterval(3 * 60 + 25)
    )
    .padding()
    .background(Color.appBg)
}

#Preview("Nearly there! (5-20 min)") {
    CaffeineStatusCard(
        canDrinkCoffee: false,
        timeUntilCoffee: 12 * 60 + 30, // 12 minutes 30 seconds
        caffeineTime: Date().addingTimeInterval(12 * 60 + 30)
    )
    .padding()
    .background(Color.appBg)
}

#Preview("Keep at it (20-40 min)") {
    CaffeineStatusCard(
        canDrinkCoffee: false,
        timeUntilCoffee: 28 * 60 + 15, // 28 minutes 15 seconds
        caffeineTime: Date().addingTimeInterval(28 * 60 + 15)
    )
    .padding()
    .background(Color.appBg)
}

#Preview("Hold off (40+ min)") {
    CaffeineStatusCard(
        canDrinkCoffee: false,
        timeUntilCoffee: 3725, // 1 hour, 2 minutes, 5 seconds
        caffeineTime: Date().addingTimeInterval(3725)
    )
    .padding()
    .background(Color.appBg)
}
