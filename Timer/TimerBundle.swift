//
//  TimerBundle.swift
//  Timer
//
//  Created by NY on 2026/6/25.
//

import WidgetKit
import SwiftUI

@main
struct TimerBundle: WidgetBundle {
    var body: some Widget {
        Timer()
        TimerControl()
        TimerLiveActivity()
    }
}
