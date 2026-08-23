import SwiftUI
import WidgetKit

@main
struct BrewClockWidgetBundle: WidgetBundle {
    var body: some Widget {
        MorningStatusWidget()
        MorningChartWidget()
    }
}
