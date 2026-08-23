import SwiftUI

extension Color {
    // Adaptive backgrounds - warm sunrise in light mode, dark in dark mode
    static let appBg = Color(light: Color(red: 1.0, green: 0.98, blue: 0.94),            // Warm cream #FFF9F0
                             dark: Color(red: 0.039, green: 0.039, blue: 0.059))         // #0A0A0F
    static let appBgCard = Color(light: Color(red: 1.0, green: 0.99, blue: 0.97),        // Soft warm white #FFFDF8
                                 dark: Color(red: 0.078, green: 0.078, blue: 0.125))     // #141420
    static let appBgCardLight = Color(light: Color(red: 0.99, green: 0.96, blue: 0.91),  // Light peachy #FDF5E8
                                      dark: Color(red: 0.110, green: 0.110, blue: 0.180)) // #1C1C2E
    static let appSurface = Color(light: Color(red: 0.98, green: 0.94, blue: 0.88),      // Warm tan #FAF0E0
                                  dark: Color(red: 0.133, green: 0.133, blue: 0.220))    // #222238
    
    // Accent colors - same in both modes
    static let appAccent = Color(red: 0.961, green: 0.651, blue: 0.137)       // #F5A623
    static let appAccentWarm = Color(red: 0.910, green: 0.455, blue: 0.310)   // #E8744F
    static let appAccentCool = Color(red: 0.290, green: 0.565, blue: 0.851)   // #4A90D9
    static let appAccentGreen = Color(red: 0.204, green: 0.827, blue: 0.600)  // #34D399
    
    // Text colors - adaptive (warm tones in light mode)
    static let appTextPrimary = Color(light: Color(red: 0.25, green: 0.20, blue: 0.15),   // Warm dark brown #3F3326
                                      dark: Color(red: 0.941, green: 0.929, blue: 0.910)) // #F0EDE8
    static let appTextSecondary = Color(light: Color(red: 0.50, green: 0.42, blue: 0.35), // Warm medium brown #806B59
                                        dark: Color(red: 0.541, green: 0.525, blue: 0.596)) // #8A8698
    static let appTextMuted = Color(light: Color(red: 0.65, green: 0.58, blue: 0.52),     // Warm light brown #A69485
                                    dark: Color(red: 0.353, green: 0.337, blue: 0.439))  // #5A5670
    
    // Border - adaptive (warm in light mode)
    static let appBorder = Color(light: Color(red: 0.92, green: 0.88, blue: 0.82),        // Warm beige border #EBE0D1
                                 dark: Color(red: 0.165, green: 0.165, blue: 0.243))     // #2A2A3E
    
    // Status colors - same in both modes
    static let appDanger = Color(red: 0.937, green: 0.267, blue: 0.267)       // #EF4444
    static let appCortisolHigh = Color(red: 0.961, green: 0.620, blue: 0.043) // #F59E0B
    static let appCortisolMid = Color(red: 0.976, green: 0.451, blue: 0.086)  // #F97316
    static let appCortisolLow = Color(red: 0.231, green: 0.510, blue: 0.965)  // #3B82F6
    static let appCoffeeGreen = Color(red: 0.133, green: 0.773, blue: 0.369)  // #22C55E
    static let appCoffeeBrown = Color(red: 0.831, green: 0.569, blue: 0.361)  // #D4915C
}
// Helper to create adaptive colors
extension Color {
    init(light: Color, dark: Color) {
        #if os(watchOS)
        // watchOS has no dynamic trait-based colors and always renders on a
        // dark background, so use the dark variant directly.
        self = dark
        #else
        self.init(UIColor { traitCollection in
            switch traitCollection.userInterfaceStyle {
            case .light:
                return UIColor(light)
            case .dark:
                return UIColor(dark)
            case .unspecified:
                return UIColor(light)
            @unknown default:
                return UIColor(light)
            }
        })
        #endif
    }
}

