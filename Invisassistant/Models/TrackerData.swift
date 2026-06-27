import Foundation
import Combine
import SwiftUI

class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    @AppStorage("startDate") var startDate: Double = Date().timeIntervalSince1970
    @AppStorage("totalAligners") var totalAligners: Int = 0
    @AppStorage("minWearHours") var minWearHours: Int = 22
    @AppStorage("isConfigured") var isConfigured: Bool = false
    
    // Tracking State
    @AppStorage("isWearing") var isWearing: Bool = true
    @AppStorage("removedAt") var removedAt: Double = 0
    @AppStorage("currentAlignerIndex") var currentAlignerIndex: Int = 1
    
    func saveSettings(startDate: Date, totalAligners: Int, minWearHours: Int) {
        self.startDate = startDate.timeIntervalSince1970
        self.totalAligners = totalAligners
        self.minWearHours = minWearHours
        self.isConfigured = true
    }
}
