//
//  BrewClockWidgetBundle.swift
//  BrewClockWidget
//
//  Created by Rob Farley on 20/06/2026.
//

import WidgetKit
import SwiftUI

@main
struct BrewClockWidgetBundle: WidgetBundle {
    var body: some Widget {
        // Arc-style status widget shelved for now; may return in a future release.
        // MorningStatusWidget()
        MorningChartWidget()
        MorningCountdownWidget()
    }
}
