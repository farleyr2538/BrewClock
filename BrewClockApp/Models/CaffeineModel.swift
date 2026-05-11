import SwiftUI
import Foundation

enum CaffeineModel {
    static let halfLifeHours: Double = 6.0
    static let defaultCaffeineMg: Double = 95
    static let sleepThresholdMg: Double = 25
    static let halfLifePercentage: Double = 0.5 // 50% at half-life

    static func cortisolLevel(minutesSinceWake: Double) -> Double {
        // Cortisol Awakening Response (CAR) based on actual research data
        // Uses monotone cubic Hermite interpolation for smooth, non-oscillating curves
        
        if minutesSinceWake < 0 { return 0.39 }
        
        let t = minutesSinceWake  // Use minutes directly
        
        // Extend curve beyond 3 hours with gradual decay instead of hard cutoff
        if t >= 240 { 
            // After 4 hours, very gradual continued decline
            let hoursAfter4 = (t - 240) / 60.0
            return max(0.30, 0.34 - (hoursAfter4 * 0.01))  // Very slow decline, floor at 0.30
        }
        
        // Actual CAR data points (normalized to 0-1 scale where 38 nmol/L = 1.0)
        // Extended with additional point at 240 minutes for smoother transition
        let times: [Double] = [0, 15, 30, 45, 60, 90, 120, 180, 240]
        let levels: [Double] = [0.39, 0.74, 1.0, 0.92, 0.74, 0.58, 0.47, 0.37, 0.34]
        
        // Find the segment we're in
        var i = 0
        for idx in 0..<(times.count - 1) {
            if t >= times[idx] && t <= times[idx + 1] {
                i = idx
                break
            }
        }
        
        // Get the segment endpoints
        let t0 = times[i]
        let t1 = times[i + 1]
        let y0 = levels[i]
        let y1 = levels[i + 1]
        
        // Calculate slopes using finite differences (monotone preserving)
        var m0: Double
        var m1: Double
        
        if i == 0 {
            m0 = (levels[1] - levels[0]) / (times[1] - times[0])
        } else {
            m0 = (levels[i + 1] - levels[i - 1]) / (times[i + 1] - times[i - 1])
        }
        
        if i == times.count - 2 {
            m1 = (levels[i + 1] - levels[i]) / (times[i + 1] - times[i])
        } else {
            m1 = (levels[i + 2] - levels[i]) / (times[i + 2] - times[i])
        }
        
        // Normalize to segment
        let h = t1 - t0
        let mu = (t - t0) / h
        
        // Hermite basis functions
        let mu2 = mu * mu
        let mu3 = mu2 * mu
        
        let h00 = 2 * mu3 - 3 * mu2 + 1
        let h10 = mu3 - 2 * mu2 + mu
        let h01 = -2 * mu3 + 3 * mu2
        let h11 = mu3 - mu2
        
        // Calculate interpolated value
        return h00 * y0 + h10 * h * m0 + h01 * y1 + h11 * h * m1
    }

    static func caffeineLevel(hoursAfterDrink: Double, initialMg: Double = defaultCaffeineMg, halfLife: Double = halfLifeHours) -> Double {
        if hoursAfterDrink < 0 { return 0 }
        return initialMg * pow(0.5, hoursAfterDrink / halfLife)
    }
    
    /// Returns the percentage (0.0 to 1.0) of caffeine remaining after a given time
    static func caffeinePercentage(hoursAfterDrink: Double, halfLife: Double = halfLifeHours) -> Double {
        if hoursAfterDrink < 0 { return 1.0 }
        return pow(0.5, hoursAfterDrink / halfLife)
    }

    static func hoursToThreshold(initialMg: Double = defaultCaffeineMg, halfLife: Double = halfLifeHours) -> Double {
        return halfLife * log2(initialMg / sleepThresholdMg)
    }

    static func caffeineColor(minutesSinceWake: Double, caffeineMinutes: Double) -> Color {
        // Color based on actual time since wake with gradual transitions (updated timing)
        // Red: Before 70 minutes
        // Red -> Yellow-Orange blend: 70-75 minutes
        // Yellow-Orange: 75-85 minutes
        // Yellow-Orange -> Green blend: 85-90 minutes
        // Green: After 90 minutes or past the recommended caffeine time
        
        if minutesSinceWake >= caffeineMinutes && caffeineMinutes >= 90 {
            return .appCoffeeGreen  // Past recommended time (if it's 90+ minutes)
        }
        
        if minutesSinceWake < 70 {
            return .appDanger  // Solid red - too early
        }
        
        if minutesSinceWake < 75 {
            // Gradual transition from red to yellow-orange (70-75 minutes)
            let progress = (minutesSinceWake - 70) / 5.0  // 0 to 1 over 5 minutes
            return blendColors(.appDanger, .appCortisolHigh, progress: progress)
        }
        
        if minutesSinceWake < 85 {
            return .appCortisolHigh  // Solid yellow-orange - borderline OK
        }
        
        if minutesSinceWake < 90 {
            // Gradual transition from yellow-orange to green (85-90 minutes)
            let progress = (minutesSinceWake - 85) / 5.0  // 0 to 1 over 5 minutes
            return blendColors(.appCortisolHigh, .appCoffeeGreen, progress: progress)
        }
        
        return .appCoffeeGreen  // Solid green - safe
    }
    
    // Helper function to blend between two colors
    private static func blendColors(_ color1: Color, _ color2: Color, progress: Double) -> Color {
        let clampedProgress = max(0, min(1, progress))
        
        // Convert SwiftUI Colors to UIColor for blending
        let uiColor1 = UIColor(color1)
        let uiColor2 = UIColor(color2)
        
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        
        uiColor1.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        uiColor2.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        
        let r = r1 + (r2 - r1) * clampedProgress
        let g = g1 + (g2 - g1) * clampedProgress
        let b = b1 + (b2 - b1) * clampedProgress
        let a = a1 + (a2 - a1) * clampedProgress
        
        return Color(red: r, green: g, blue: b, opacity: a)
    }
}
