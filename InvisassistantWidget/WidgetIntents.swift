import AppIntents
import SwiftData
import Foundation

struct WearAlignerIntent: AppIntent {
    static var title: LocalizedStringResource = "牙套戴回去了"
    static var description: IntentDescription = "停止記錄未戴時間"
    
    func perform() async throws -> some IntentResult {
        let store = SettingsManager.store
        let isWearing = store.object(forKey: "isWearing") as? Bool ?? true
        if !isWearing {
            let removedAt = store.double(forKey: "removedAt")
            if removedAt > 0 {
                let removedDate = Date(timeIntervalSince1970: removedAt)
                let now = Date()
                
                // Commit not worn time
                await MainActor.run {
                    commitCrossDayTimeNotWorn(from: removedDate, to: now)
                }
            }
            
            store.set(true, forKey: "isWearing")
            store.set(0.0, forKey: "removedAt")
            await AlignerNotificationScheduler.cancelQuotaWarning()
        }
        return .result()
    }
    
    @MainActor
    private func commitCrossDayTimeNotWorn(from startDate: Date, to endDate: Date) {
        let store = SettingsManager.store
        let index = store.object(forKey: "currentAlignerIndex") as? Int ?? 1
        let modelContext = SharedModelContainer.shared.container.mainContext
        
        var currentStart = startDate
        let calendar = Calendar.current
        
        while currentStart < endDate {
            let startOfNextDay = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: currentStart)!)
            let currentEnd = min(endDate, startOfNextDay)
            let seconds = currentEnd.timeIntervalSince(currentStart)
            
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            let dateKey = formatter.string(from: currentStart)
            
            let descriptor = FetchDescriptor<DailyRecord>(predicate: #Predicate { $0.dateKey == dateKey && $0.alignerIndex == index })
            if let fetched = try? modelContext.fetch(descriptor), let record = fetched.first {
                record.notWornSeconds += max(0, seconds)
            } else {
                let newRecord = DailyRecord(dateKey: dateKey, alignerIndex: index, notWornSeconds: max(0, seconds))
                modelContext.insert(newRecord)
            }
            
            currentStart = currentEnd
        }
        
        try? modelContext.save()
    }
}

struct RemoveAlignerIntent: AppIntent {
    static var title: LocalizedStringResource = "牙套拿下來了"
    static var description: IntentDescription = "開始記錄未戴時間"
    
    func perform() async throws -> some IntentResult {
        let store = SettingsManager.store
        let isWearing = store.object(forKey: "isWearing") as? Bool ?? true
        if isWearing {
            let removedAt = Date()
            store.set(false, forKey: "isWearing")
            store.set(removedAt.timeIntervalSince1970, forKey: "removedAt")
            await AlignerNotificationScheduler.scheduleQuotaWarning(removedAt: removedAt)
        }
        return .result()
    }
}
