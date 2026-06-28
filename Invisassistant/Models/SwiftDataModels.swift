import SwiftData
import Foundation

@Model
class AlignerInfo {
    var index: Int
    var durationDays: Int
    
    init(index: Int, durationDays: Int) {
        self.index = index
        self.durationDays = durationDays
    }
}

@Model
class DailyRecord {
    @Attribute(.unique) var dateKey: String // YYYY-MM-DD
    var alignerIndex: Int
    var notWornSeconds: Double
    
    init(dateKey: String, alignerIndex: Int, notWornSeconds: Double) {
        self.dateKey = dateKey
        self.alignerIndex = alignerIndex
        self.notWornSeconds = notWornSeconds
    }
}

@Model
class AppointmentRecord {
    @Attribute(.unique) var dateKey: String // YYYY-MM-DD
    var time: String // HH:mm
    
    init(dateKey: String, time: String) {
        self.dateKey = dateKey
        self.time = time
    }
}
