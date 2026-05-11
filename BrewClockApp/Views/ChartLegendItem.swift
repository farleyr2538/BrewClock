import SwiftUI

struct ChartLegendItem: View {
    let color: Color
    let label: String
    let isDot: Bool
    
    var body: some View {
        HStack(spacing: 6) {
            if isDot {
                ZStack {
                    Circle()
                        .fill(Color.appAccent.opacity(0.2))
                        .frame(width: 9, height: 9)
                    Circle()
                        .fill(.white)
                        .frame(width: 5, height: 5)
                }
            } else {
                RoundedRectangle(cornerRadius: 2)
                    .fill(color.opacity(0.6))
                    .frame(width: 14, height: 2.5)
            }
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextMuted)
        }
    }
}

#Preview("Line Legend") {
    HStack(spacing: 16) {
        ChartLegendItem(color: .appCoffeeGreen, label: "Caffeine OK zone", isDot: false)
        ChartLegendItem(color: .appAccent, label: "Cortisol", isDot: false)
    }
    .padding()
    .background(Color.appBg)
}

#Preview("Dot Legend") {
    ChartLegendItem(color: .white, label: "Now", isDot: true)
        .padding()
        .background(Color.appBg)
}

#Preview("All Legend Items") {
    HStack(spacing: 16) {
        ChartLegendItem(color: .white, label: "Now", isDot: true)
        ChartLegendItem(color: .appCoffeeGreen, label: "Caffeine OK zone", isDot: false)
        ChartLegendItem(color: .appAccent, label: "Cortisol", isDot: false)
    }
    .padding()
    .background(Color.appBg)
}
