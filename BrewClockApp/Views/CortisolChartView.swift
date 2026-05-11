import SwiftUI
import Charts

struct CortisolDataPoint: Identifiable {
    let id: Int
    let minutes: Double
    let level: Double
    let greenZoneLevel: Double  // 0 when not in green zone, curve level when in green zone
}

struct CortisolChartView: View {
    let wakeTime: Date
    let caffeineTime: Date

    @State private var selectedMinutes: Double?
    @State private var lastHapticMinute: Double = -999

    private var now: Date { Date() }

    private var minutesSinceWake: Double {
        now.timeIntervalSince(wakeTime) / 60
    }

    private var caffeineMinutes: Double {
        caffeineTime.timeIntervalSince(wakeTime) / 60
    }

    private var minMinutes: Double {
        min(0, minutesSinceWake - 10)
    }

    private var maxMinutes: Double {
        max(minutesSinceWake + 15, caffeineMinutes + 10, 60)
    }

    private var caffeineThresholdLevel: Double {
        CaffeineModel.cortisolLevel(minutesSinceWake: caffeineMinutes)
    }

    private var dataPoints: [CortisolDataPoint] {
        // Create data points every 1 minute for smooth curves
        let range = maxMinutes - minMinutes
        let threshold = caffeineThresholdLevel
        let stepSize = 1.0  // Every minute for smoothness
        
        var points: [CortisolDataPoint] = []
        var currentMinutes = minMinutes
        var id = 0
        
        while currentMinutes <= maxMinutes {
            let level = CaffeineModel.cortisolLevel(minutesSinceWake: currentMinutes)
            
            // Green zone: anywhere cortisol level is at or below the caffeine threshold
            let inGreenZone = level <= (threshold + 0.001)
            let greenLevel = inGreenZone ? level : 0
            
            points.append(CortisolDataPoint(
                id: id,
                minutes: currentMinutes,
                level: level,
                greenZoneLevel: greenLevel
            ))
            
            currentMinutes += stepSize
            id += 1
        }
        
        return points
    }
    
    private var lineGradient: LinearGradient {
        let range = maxMinutes - minMinutes
        
        // Calculate gradient stops based on actual time thresholds
        let stop90 = max(0, min(1, (90 - minMinutes) / range))
        let stop120 = max(0, min(1, (120 - minMinutes) / range))
        
        return LinearGradient(
            stops: [
                Gradient.Stop(color: .appDanger, location: 0.0),
                Gradient.Stop(color: .appDanger, location: stop90),
                Gradient.Stop(color: .appCortisolMid, location: stop90),
                Gradient.Stop(color: .appCortisolMid, location: stop120),
                Gradient.Stop(color: .appCoffeeGreen, location: stop120),
                Gradient.Stop(color: .appCoffeeGreen, location: 1.0)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    
    // Separate continuous green zone segments for proper rendering
    private var greenZoneSegments: [[CortisolDataPoint]] {
        var segments: [[CortisolDataPoint]] = []
        var currentSegment: [CortisolDataPoint] = []
        
        for point in dataPoints {
            if point.greenZoneLevel > 0 {
                currentSegment.append(point)
            } else {
                if !currentSegment.isEmpty {
                    segments.append(currentSegment)
                    currentSegment = []
                }
            }
        }
        
        // Don't forget the last segment if it's still open
        if !currentSegment.isEmpty {
            segments.append(currentSegment)
        }
        
        return segments
    }

    var body: some View {
        Chart {
            // Main cortisol curve fill (draw first, underneath)
            ForEach(dataPoints) { point in
                AreaMark(
                    x: .value("Minutes", point.minutes),
                    yStart: .value("Level", 0),
                    yEnd: .value("Level", point.level)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.appAccent.opacity(0.15), Color.appAccent.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.catmullRom)
            }
            
            // Green zone fill (caffeine OK area) — draw each continuous segment separately
            ForEach(Array(greenZoneSegments.enumerated()), id: \.offset) { segmentIndex, segment in
                ForEach(segment) { point in
                    AreaMark(
                        x: .value("Minutes", point.minutes),
                        yStart: .value("Level", 0),
                        yEnd: .value("GreenLevel", point.greenZoneLevel)
                    )
                    .foregroundStyle(Color.appCoffeeGreen.opacity(0.3))
                    .interpolationMethod(.catmullRom)
                }
            }

            // Main cortisol curve line - smooth gradient from red to orange to green
            ForEach(dataPoints) { point in
                LineMark(
                    x: .value("Minutes", point.minutes),
                    y: .value("Level", point.level)
                )
                .foregroundStyle(lineGradient)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .interpolationMethod(.catmullRom)
            }

            // Caffeine threshold dashed line
            RuleMark(y: .value("Threshold", caffeineThresholdLevel))
                .foregroundStyle(Color.appCoffeeGreen.opacity(0.45))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .annotation(position: .trailing, spacing: 4) {
                    Text("\(Int(caffeineThresholdLevel * 100))%")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Color.appCoffeeGreen.opacity(0.7))
                }

            // Current time marker
            if minutesSinceWake >= minMinutes && minutesSinceWake <= maxMinutes {
                let currentLevel = CaffeineModel.cortisolLevel(minutesSinceWake: max(0, minutesSinceWake))
                RuleMark(x: .value("Now", minutesSinceWake))
                    .foregroundStyle(Color.appTextPrimary.opacity(0.25))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))

                PointMark(
                    x: .value("Now", minutesSinceWake),
                    y: .value("Level", currentLevel)
                )
                .foregroundStyle(.white)
                .symbolSize(50)

                PointMark(
                    x: .value("Now", minutesSinceWake),
                    y: .value("Level", currentLevel)
                )
                .foregroundStyle(Color.appAccent)
                .symbolSize(15)
            }

            // Tooltip selection
            if let selected = selectedMinutes {
                let level = CaffeineModel.cortisolLevel(minutesSinceWake: selected)
                RuleMark(x: .value("Selected", selected))
                    .foregroundStyle(CaffeineModel.caffeineColor(minutesSinceWake: selected, caffeineMinutes: caffeineMinutes).opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1))

                PointMark(
                    x: .value("Selected", selected),
                    y: .value("Level", level)
                )
                .foregroundStyle(CaffeineModel.caffeineColor(minutesSinceWake: selected, caffeineMinutes: caffeineMinutes))
                .symbolSize(40)
            }
        }
        .chartXScale(domain: minMinutes...maxMinutes)
        .chartYScale(domain: 0...1.1)
        .chartXAxis {
            AxisMarks(values: .stride(by: 30)) { value in
                if let minutes = value.as(Double.self) {
                    AxisValueLabel {
                        Text(formatMinuteLabel(minutes))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                    }
                    AxisTick(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(Color.appTextMuted)
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: [0.25, 0.5, 0.75]) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [4, 6]))
                    .foregroundStyle(Color.appSurface)
                AxisValueLabel {
                    EmptyView()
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
                                if let minutes: Double = proxy.value(atX: x) {
                                    let clamped = max(minMinutes, min(minutes, maxMinutes))
                                    selectedMinutes = clamped
                                    
                                    // Only trigger haptic every 5 minutes of movement
                                    if abs(clamped - lastHapticMinute) >= 5.0 {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        lastHapticMinute = clamped
                                    }
                                }
                            }
                            .onEnded { _ in
                                selectedMinutes = nil
                                lastHapticMinute = -999  // Reset for next gesture
                            }
                    )
            }
        }
        .chartBackground { _ in
            Color.clear
        }
        .frame(height: 180)
        .overlay(alignment: .top) {
            if let selected = selectedMinutes {
                let level = CaffeineModel.cortisolLevel(minutesSinceWake: selected)
                let color = CaffeineModel.caffeineColor(minutesSinceWake: selected, caffeineMinutes: caffeineMinutes)
                tooltipView(level: level, minutes: selected, color: color)
            }
        }
    }

    @ViewBuilder
    private func tooltipView(level: Double, minutes: Double, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(Int(level * 100))%")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(color)
            Text(formatMinuteLabel(minutes))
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

    private func formatMinuteLabel(_ m: Double) -> String {
        if m < 0 {
            return "-\(Int(abs(m)))m"
        }
        if abs(m) < 1 { return "Wake" }
        if m < 60 { return "+\(Int(m))m" }
        let hours = Int(m) / 60
        let mins = Int(m) % 60
        if mins == 0 { return "+\(hours)h" }
        return "+\(hours):\(String(format: "%02d", mins))"
    }
}
#Preview {
    VStack(spacing: 20) {
        Text("Cortisol Chart Preview")
            .font(.headline)
        
        // Preview with wake time 2 hours ago, caffeine time 90 minutes after wake
        CortisolChartView(
            wakeTime: Calendar.current.date(byAdding: .hour, value: -2, to: Date()) ?? Date(),
            caffeineTime: Calendar.current.date(byAdding: .minute, value: -30, to: Date()) ?? Date()
        )
        .padding()
        .background(Color(uiColor: .systemBackground))
        
        Spacer()
    }
    .padding()
}

