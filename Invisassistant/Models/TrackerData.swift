import Foundation
import Combine
import SwiftUI
import WidgetKit

class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    static let appGroupID = "group.com.ny.invisassistant.app"
    static let store = UserDefaults(suiteName: appGroupID)!
    
    // Read/write the shared store
    var startDate: Double {
        get { Self.store.object(forKey: "startDate") as? Double ?? Date().timeIntervalSince1970 }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "startDate") }
    }
    var totalAligners: Int {
        get { Self.store.integer(forKey: "totalAligners") }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "totalAligners") }
    }
    var minWearHours: Int {
        get { Self.store.object(forKey: "minWearHours") as? Int ?? 20 }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "minWearHours") }
    }
    var isConfigured: Bool {
        get { Self.store.bool(forKey: "isConfigured") }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "isConfigured") }
    }

    // Tracking State
    var isWearing: Bool {
        get { Self.store.object(forKey: "isWearing") as? Bool ?? true }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "isWearing") }
    }
    var removedAt: Double {
        get { Self.store.double(forKey: "removedAt") }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "removedAt") }
    }
    var currentAlignerIndex: Int {
        get { Self.store.object(forKey: "currentAlignerIndex") as? Int ?? 1 }
        set { objectWillChange.send(); Self.store.set(newValue, forKey: "currentAlignerIndex") }
    }
    
    func saveSettings(startDate: Date, totalAligners: Int, minWearHours: Int) {
        self.startDate = startDate.timeIntervalSince1970
        self.totalAligners = totalAligners
        self.minWearHours = minWearHours
        self.isConfigured = true
        WidgetCenter.shared.reloadAllTimelines()
    }
}
