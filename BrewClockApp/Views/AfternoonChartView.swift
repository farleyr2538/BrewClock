import SwiftUI
import Charts

struct CaffeineDataPoint: Identifiable {
    let id: Int
    let hours: Double
    let percentage: Double  // 0.0 to 1.0 (100%)
}

struct AfternoonChartView: View {
    let bedtime: Date
    let caffeineMg: Int
    let clearanceHours: Double
    var currentTime: Date = Date()

    @State private var selectedHours: Double?
    @State private var lastHapticMinute: Int?

    private var now: Date { currentTime }

    private var hoursToBed: Double {
        max(0, bedtime.timeIntervalSince(now) / 3600)
    }
    
    // Add padding on the left side (negative start time)
    private var minHours: Double {
        -(hoursToBed * 0.08)  // Same proportional padding as right side
    }

    // X-axis should go from minHours (with left padding) to slightly past bedtime for visual padding
    private var maxHours: Double {
        hoursToBed * 1.08  // Bedtime will be at ~93% of the way across
    }

    private var dataPoints: [CaffeineDataPoint] {
        let steps = 100

        return (0...steps).map { i in
            let hours = (Double(i) / Double(steps)) * hoursToBed
            let percentage = CaffeineModel.caffeinePercentage(hoursAfterDrink: hours, halfLife: clearanceHours)

            return CaffeineDataPoint(id: i, hours: hours, percentage: percentage)
        }
    }
    
    // Whether user will reach half-life before bedtime
    private var willReachHalfLife: Bool {
        hoursToBed >= clearanceHours
    }
    
    // Percentage of caffeine at bedtime
    private var percentageAtBedtime: Double {
        CaffeineModel.caffeinePercentage(hoursAfterDrink: hoursToBed, halfLife: clearanceHours)
    }

    var body: some View {
        Chart {
            // Main caffeine decay line
            ForEach(dataPoints) { point in
                LineMark(
                    x: .value("Hours", point.hours),
                    y: .value("Percentage", point.percentage)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [.appCoffeeBrown, .appAccent, .appAccentCool.opacity(0.6)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .interpolationMethod(.catmullRom)
            }
            
            // Half-life threshold line (50%)
            RuleMark(y: .value("Half-life", 0.5))
                .foregroundStyle(Color.appCoffeeGreen)
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [6, 4]))
            
            // Bedtime marker (vertical line)
            RuleMark(x: .value("Bedtime", hoursToBed))
                .foregroundStyle(Color.appAccentCool.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))

            // Starting point (now) - with double circle like morning chart
            // Outer white circle
            PointMark(
                x: .value("Hours", 0),
                y: .value("Percentage", 1.0)
            )
            .foregroundStyle(.white)
            .symbolSize(50)
            .zIndex(1002)

            // Inner colored circle
            PointMark(
                x: .value("Hours", 0),
                y: .value("Percentage", 1.0)
            )
            .foregroundStyle(Color.appCoffeeBrown)
            .symbolSize(15)
            .zIndex(1003)
            
            // Bedtime point on curve
            let bedtimePercentage = percentageAtBedtime
            
            // Outer circle
            PointMark(
                x: .value("Bedtime", hoursToBed),
                y: .value("Percentage", bedtimePercentage)
            )
            .foregroundStyle(.white)
            .symbolSize(40)
            .zIndex(1000)
            
            // Inner colored circle based on whether it's safe
            PointMark(
                x: .value("Bedtime", hoursToBed),
                y: .value("Percentage", bedtimePercentage)
            )
            .foregroundStyle(bedtimePercentage <= 0.5 ? Color.appCoffeeGreen : Color.appAccentWarm)
            .symbolSize(12)
            .zIndex(1001)

            // Tooltip selection
            if let selected = selectedHours {
                let percentage = CaffeineModel.caffeinePercentage(hoursAfterDrink: max(0, selected), halfLife: clearanceHours)
                let color: Color = percentage <= 0.5 ? .appCoffeeGreen : percentage <= 0.75 ? .appCortisolHigh : .appAccentWarm

                RuleMark(x: .value("Selected", selected))
                    .foregroundStyle(color.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1))

                PointMark(
                    x: .value("Selected", selected),
                    y: .value("Percentage", percentage)
                )
                .foregroundStyle(color)
                .symbolSize(40)
            }
        }
        .chartXScale(domain: minHours...maxHours)
        .chartYScale(domain: 0...1.0)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                if let hours = value.as(Double.self) {
                    AxisValueLabel {
                        Text(formatHourLabel(hours))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                    }
                    AxisTick(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(Color.appTextMuted)
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: [0.25, 0.5, 0.75, 1.0]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [4, 6]))
                    .foregroundStyle(Color.appSurface)
                if let percentage = value.as(Double.self) {
                    AxisValueLabel {
                        Text("\(Int(percentage * 100))%")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                    }
                }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                guard let plotFrame = proxy.plotFrame else { return }
                                let x = value.location.x - geometry[plotFrame].origin.x
                                if let hours: Double = proxy.value(atX: x) {
                                    let clamped = max(minHours, min(hours, maxHours))
                                    selectedHours = clamped
                                    
                                    // Only trigger haptic when crossing into a new minute
                                    let minutes = Int((clamped * 60).rounded())
                                    if lastHapticMinute != minutes {
                                        lastHapticMinute = minutes
                                        UISelectionFeedbackGenerator().selectionChanged()
                                    }
                                }
                            }
                            .onEnded { _ in
                                selectedHours = nil
                                lastHapticMinute = nil
                            }
                    )
            }
        }
        .frame(height: 180)
        .overlay(alignment: .top) {
            if let selected = selectedHours {
                let percentage = CaffeineModel.caffeinePercentage(hoursAfterDrink: max(0, selected), halfLife: clearanceHours)
                let color: Color = percentage <= 0.5 ? .appCoffeeGreen : percentage <= 0.75 ? .appCortisolHigh : .appAccentWarm
                let futureDate = now.addingTimeInterval(max(0, selected) * 3600)
                tooltipView(percentage: percentage, time: futureDate, color: color)
            }
        }
    }

    @ViewBuilder
    private func tooltipView(percentage: Double, time: Date, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(Int(percentage * 100))%")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(color)
            Text(formatTimeOfDay(time))
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color.appTextMuted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(color, lineWidth: 1.5)
        )
    }

    private func formatHourLabel(_ hours: Double) -> String {
        // Convert hours from now to actual time of day
        let futureTime = now.addingTimeInterval(hours * 3600)
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: futureTime)
    }

    private func formatTimeOfDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
}

#Preview("Afternoon Chart - Standard") {
    let calendar = Calendar.current
    var bedtimeComponents = calendar.dateComponents([.year, .month, .day], from: Date())
    bedtimeComponents.hour = 22
    bedtimeComponents.minute = 0
    let bedtime = calendar.date(from: bedtimeComponents) ?? Date()
    
    return VStack {
        AfternoonChartView(
            bedtime: bedtime,
            caffeineMg: 95,
            clearanceHours: 6.0
        )
        .padding()
    }
    .background(Color.appBg)
}

#Preview("Afternoon Chart - High Caffeine") {
    let calendar = Calendar.current
    var bedtimeComponents = calendar.dateComponents([.year, .month, .day], from: Date())
    bedtimeComponents.hour = 21
    bedtimeComponents.minute = 0
    let bedtime = calendar.date(from: bedtimeComponents) ?? Date()
    
    return VStack {
        AfternoonChartView(
            bedtime: bedtime,
            caffeineMg: 150,
            clearanceHours: 8.0
        )
        .padding()
    }
    .background(Color.appBg)
}

#Preview("Afternoon Chart - Low Caffeine") {
    let calendar = Calendar.current
    var bedtimeComponents = calendar.dateComponents([.year, .month, .day], from: Date())
    bedtimeComponents.hour = 23
    bedtimeComponents.minute = 30
    let bedtime = calendar.date(from: bedtimeComponents) ?? Date()
    
    return VStack {
        AfternoonChartView(
            bedtime: bedtime,
            caffeineMg: 50,
            clearanceHours: 6.0
        )
        .padding()
    }
    .background(Color.appBg)
}

