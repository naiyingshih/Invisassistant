import Foundation
import Combine
import SwiftUI
import WidgetKit

class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    static let appGroupID = "group.com.ny.invisassistant.app"
    static let store = UserDefaults(suiteName: appGroupID)!
    
    @AppStorage("startDate", store: store) var startDate: Double = Date().timeIntervalSince1970
    @AppStorage("totalAligners", store: store) var totalAligners: Int = 0
    @AppStorage("minWearHours", store: store) var minWearHours: Int = 22
    @AppStorage("isConfigured", store: store) var isConfigured: Bool = false
    
    // Tracking State
    @AppStorage("isWearing", store: store) var isWearing: Bool = true
    @AppStorage("removedAt", store: store) var removedAt: Double = 0
    @AppStorage("currentAlignerIndex", store: store) var currentAlignerIndex: Int = 1
    
    func saveSettings(startDate: Date, totalAligners: Int, minWearHours: Int) {
        self.startDate = startDate.timeIntervalSince1970
        self.totalAligners = totalAligners
        self.minWearHours = minWearHours
        self.isConfigured = true
        WidgetCenter.shared.reloadAllTimelines()
    }
}
