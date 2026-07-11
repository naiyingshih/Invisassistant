//
//  InvisassistantWidgetBundle.swift
//  InvisassistantWidget
//
//  Created by NY on 2026/7/5.
//

import WidgetKit
import SwiftUI

@main
struct InvisassistantWidgetBundle: WidgetBundle {
    var body: some Widget {
        InvisassistantWidget()
        InvisassistantWidgetControl()
        InvisassistantWidgetLiveActivity()
    }
}
