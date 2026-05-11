import SwiftUI
import Charts

struct CortisolDataPoint: Identifiable {
    let id: Int
    let minutes: Double
    let level: Double
    let greenZoneLevel: Double  // 0 when not in green zone, curve level when in green zone
}

struct MorningChartView: View {
    let wakeTime: Date
    let caffeineTime: Date
    var currentTime: Date = Date()
    
    @State private var selectedMinutes: Double?
    @State private var lastHapticMinute: Double = -999
    @State private var lastUpdateTime: Date = Date.distantPast
    
    private var now: Date { currentTime }
    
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
        // Extend the graph to at least 3 hours (180 minutes), or current time if later
        return max(180, minutesSinceWake + 10)
    }
    
    private var caffeineThresholdLevel: Double {
        CaffeineModel.cortisolLevel(minutesSinceWake: caffeineMinutes)
    }
    
    // Create a gradient that transitions colors at the correct time points (adjusted earlier)
    private var lineGradient: LinearGradient {
        let range = maxMinutes - minMinutes
        
        // Calculate where transitions occur - red lasts longer, shorter orange zone
        // Orange starts at 70 minutes
        // Green starts at 90 minutes
        let redToOrangePosition = max(0, min(1, (70 - minMinutes) / range))
        let orangeToGreenPosition = max(0, min(1, (90 - minMinutes) / range))
        
        // Wider blend zones for smoother, more gradual transitions (15% blend zone)
        let blendZone = 0.15
        
        // Build gradient stops with smooth transitions
        var stops: [Gradient.Stop] = []
        
        // If we start before 70 minutes, include red
        if minMinutes < 70 {
            stops.append(Gradient.Stop(color: .appDanger, location: 0))
            // Start fading to orange well before the 70-minute mark
            if maxMinutes > 70 {
                stops.append(Gradient.Stop(color: .appDanger, location: max(0, redToOrangePosition - blendZone)))
            }
        }
        
        // If our range includes 70-90, add yellow-orange (lighter, closer to yellow)
        if minMinutes < 90 && maxMinutes > 70 {
            stops.append(Gradient.Stop(color: .appCortisolHigh, location: redToOrangePosition))
            // Start fading to green well before the 90-minute mark
            if maxMinutes > 90 {
                stops.append(Gradient.Stop(color: .appCortisolHigh, location: max(redToOrangePosition, orangeToGreenPosition - blendZone)))
            }
        }
        
        // Green for 90+
        if maxMinutes > 90 {
            stops.append(Gradient.Stop(color: .appCoffeeGreen, location: orangeToGreenPosition))
            stops.append(Gradient.Stop(color: .appCoffeeGreen, location: 1))
        }
        
        // Fallback if no stops were added
        if stops.isEmpty {
            stops = [
                Gradient.Stop(color: .appCoffeeGreen, location: 0),
                Gradient.Stop(color: .appCoffeeGreen, location: 1)
            ]
        }
        
        return LinearGradient(
            stops: stops,
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    private var dataPoints: [CortisolDataPoint] {
        // Create data points every 2 minutes for better performance
        let threshold = caffeineThresholdLevel
        let stepSize = 2.0  // Every 2 minutes instead of 1 for better performance
        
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
    
    private var redZonePoints: [CortisolDataPoint] {
        dataPoints.filter { $0.minutes < caffeineMinutes }
    }
    
    private var greenZonePoints: [CortisolDataPoint] {
        dataPoints.filter { $0.minutes >= caffeineMinutes }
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
        VStack(spacing: 0) {
            // Chart with tooltip overlay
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
                ForEach(greenZoneSegments.indices, id: \.self) { segmentIndex in
                    let segment = greenZoneSegments[segmentIndex]
                    ForEach(segment) { point in
                        greenZoneAreaMark(for: point)
                    }
                }
                
                // Main cortisol curve line - with time-based color gradient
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
                
                // Current time marker - vertical line created using RuleMark
                if minutesSinceWake >= minMinutes && minutesSinceWake <= maxMinutes {
                    let currentLevel = CaffeineModel.cortisolLevel(minutesSinceWake: max(0, minutesSinceWake))
                    // Color reflects current caffeine status with gradient (red -> orange -> green)
                    let currentDotColor: Color = CaffeineModel.caffeineColor(
                        minutesSinceWake: minutesSinceWake,
                        caffeineMinutes: caffeineMinutes
                    )
                    
                    // Vertical line drawn at current time - gray for visibility, thinner
                    RuleMark(
                        x: .value("Now", minutesSinceWake)
                    )
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                    .foregroundStyle(Color.gray.opacity(0.5))
                    
                    // Glow effect (largest circle)
                    PointMark(
                        x: .value("Now", minutesSinceWake),
                        y: .value("Level", currentLevel)
                    )
                    .foregroundStyle(Color.white.opacity(0.2))
                    .symbolSize(180)
                    
                    // Outer white circle (larger)
                    PointMark(
                        x: .value("Now", minutesSinceWake),
                        y: .value("Level", currentLevel)
                    )
                    .foregroundStyle(.white)
                    .symbolSize(100)
                    
                    // Middle ring (adds depth)
                    PointMark(
                        x: .value("Now", minutesSinceWake),
                        y: .value("Level", currentLevel)
                    )
                    .foregroundStyle(currentDotColor.opacity(0.8))
                    .symbolSize(70)
                    
                    // Inner colored circle (larger)
                    PointMark(
                        x: .value("Now", minutesSinceWake),
                        y: .value("Level", currentLevel)
                    )
                    .foregroundStyle(currentDotColor)
                    .symbolSize(40)
                }
                
                // Tooltip selection
                if let selected = selectedMinutes {
                    let level = CaffeineModel.cortisolLevel(minutesSinceWake: selected)
                    // Use the same gradient color logic as the line and dot
                    let tooltipColor: Color = CaffeineModel.caffeineColor(
                        minutesSinceWake: selected,
                        caffeineMinutes: caffeineMinutes
                    )
                    
                    RuleMark(x: .value("Selected", selected))
                        .foregroundStyle(tooltipColor.opacity(0.4))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                    
                    PointMark(
                        x: .value("Selected", selected),
                        y: .value("Level", level)
                    )
                    .foregroundStyle(tooltipColor)
                    .symbolSize(40)
                }
            }
            .chartLegend(.hidden)
            .chartXScale(domain: minMinutes...maxMinutes)
            .chartYScale(domain: 0...1.1)
            .chartXAxis {
                AxisMarks(values: .stride(by: 60)) { value in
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
                                    // Throttle updates more aggressively
                                    let now = Date()
                                    guard now.timeIntervalSince(lastUpdateTime) > 0.033 else { return }
                                    lastUpdateTime = now
                                    
                                    guard let plotFrame = proxy.plotFrame else { return }
                                    let x = value.location.x - geometry[plotFrame].origin.x
                                    if let minutes: Double = proxy.value(atX: x) {
                                        let clamped = max(minMinutes, min(minutes, maxMinutes))
                                        selectedMinutes = clamped
                                        
                                        // Trigger haptic on every minute change
                                        let currentMinute = round(clamped)
                                        if currentMinute != lastHapticMinute {
                                            UISelectionFeedbackGenerator().selectionChanged()
                                            lastHapticMinute = currentMinute
                                        }
                                    }
                                }
                                .onEnded { _ in
                                    selectedMinutes = nil
                                    lastHapticMinute = -999  // Reset for next gesture
                                }
                        )
                    
                    // Tooltip positioned above the selected point
                    if let selected = selectedMinutes,
                       let plotFrame = proxy.plotFrame {
                        let level = CaffeineModel.cortisolLevel(minutesSinceWake: selected)
                        let tooltipColor = CaffeineModel.caffeineColor(
                            minutesSinceWake: selected,
                            caffeineMinutes: caffeineMinutes
                        )
                        
                        // Calculate x position for the tooltip
                        if let xPosition = proxy.position(forX: selected) {
                            let tooltipX = xPosition + geometry[plotFrame].origin.x
                            
                            tooltipView(level: level, minutes: selected, color: tooltipColor)
                                .position(x: tooltipX, y: -25) // Position above the chart
                        }
                    }
                }
            }
            .chartBackground { _ in
                Color.clear
            }
            .frame(height: 220)
        }
    }
    
    private func greenZoneAreaMark(for point: CortisolDataPoint) -> some ChartContent {
        AreaMark(
            x: .value("Minutes", point.minutes),
            yStart: .value("Level", 0),
            yEnd: .value("GreenLevel", point.greenZoneLevel)
        )
        .foregroundStyle(Color.appCoffeeGreen.opacity(0.3))
        .interpolationMethod(.catmullRom)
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
    let now = Date()
    let wakeTime = Calendar.current.date(byAdding: .hour, value: -2, to: now) ?? now
    let caffeineTime = Calendar.current.date(byAdding: .minute, value: 90, to: wakeTime) ?? wakeTime
    
    VStack(spacing: 20) {
        
        // Preview with wake time 2 hours ago, caffeine time 90 minutes after wake
        MorningChartView(
            wakeTime: wakeTime,
            caffeineTime: caffeineTime
        )
        .padding()
        .background(Color(uiColor: .systemBackground))
        
        Spacer()
    }
    .padding()
}

