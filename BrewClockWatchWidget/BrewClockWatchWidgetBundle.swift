//
//  BrewClockWatchWidgetBundle.swift
//  BrewClockWatchWidget
//
//  Created by Rob Farley on 10/07/2026.
//

import WidgetKit
import SwiftUI

@main
struct BrewClockWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        WatchCountdownWidget()
        WatchChartWidget()
    }
}
