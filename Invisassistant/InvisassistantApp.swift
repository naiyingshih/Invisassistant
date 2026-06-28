//
//  InvisassistantApp.swift
//  Invisassistant
//
//  Created by NY on 2026/6/25.
//

import SwiftUI
import SwiftData

@main
struct InvisassistantApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: [AlignerInfo.self, DailyRecord.self, AppointmentRecord.self])
    }
}
