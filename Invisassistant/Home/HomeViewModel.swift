import Foundation
import Combine
import SwiftData
import UserNotifications

@MainActor
class HomeViewModel: ObservableObject {
    @Published var settings = SettingsManager.shared
    
    // Derived state for UI
    @Published var todayWornTime: Double = 0
    @Published var todayNotWornTime: Double = 0
    
    // Chart data
    @Published var aligners: [AlignerInfo] = []
    @Published var selectedAlignerIndex: Int = 1
    @Published var chartRecords: [DailyRecord] = []
    
    private var modelContext: ModelContext?
    private var timer: AnyCancellable?
    private var hasNotifiedToday = false
    
    init() {
        self.selectedAlignerIndex = settings.currentAlignerIndex
        
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            self?.updateDerivedState()
        }
    }
    
    func setup(modelContext: ModelContext) {
        self.modelContext = modelContext
        fetchData()
        updateDerivedState()
    }
    
    private func getTodayString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    private func fetchData() {
        guard let modelContext = modelContext else { return }
        
        // Fetch Aligners
        let descriptor = FetchDescriptor<AlignerInfo>(sortBy: [SortDescriptor(\.index)])
        if let fetchedAligners = try? modelContext.fetch(descriptor) {
            self.aligners = fetchedAligners
            
            // Generate dummy aligners if none exist
            if self.aligners.isEmpty {
                for i in 1...max(1, settings.totalAligners) {
                    let newAligner = AlignerInfo(index: i, durationDays: 10) // default 10 days
                    modelContext.insert(newAligner)
                    self.aligners.append(newAligner)
                }
                try? modelContext.save()
            }
        }
        
        loadChartData(for: selectedAlignerIndex)
    }
    
    func loadChartData(for index: Int) {
        guard let modelContext = modelContext else { return }
        self.selectedAlignerIndex = index
        let descriptor = FetchDescriptor<DailyRecord>(
            predicate: #Predicate { $0.alignerIndex == index },
            sortBy: [SortDescriptor(\.dateKey)]
        )
        if let records = try? modelContext.fetch(descriptor) {
            self.chartRecords = records
        } else {
            self.chartRecords = []
        }
    }
    
    private func updateDerivedState() {
        guard let modelContext = modelContext else { return }
        let todayKey = getTodayString()
        
        // Fetch today's record
        var todayRecord: DailyRecord?
        let index = settings.currentAlignerIndex
        
        let descriptor = FetchDescriptor<DailyRecord>(predicate: #Predicate { $0.dateKey == todayKey && $0.alignerIndex == index })
        if let fetched = try? modelContext.fetch(descriptor), let record = fetched.first {
            todayRecord = record
        }
        
        var notWorn = todayRecord?.notWornSeconds ?? 0
        if !settings.isWearing, settings.removedAt > 0 {
            let removedDate = Date(timeIntervalSince1970: settings.removedAt)
            let secondsSinceRemoved = Date().timeIntervalSince(removedDate)
            notWorn += max(0, secondsSinceRemoved)
        }
        todayNotWornTime = notWorn
        
        let secondsPassedToday = Date().timeIntervalSince(Calendar.current.startOfDay(for: Date()))
        todayWornTime = max(0, secondsPassedToday - todayNotWornTime)
        
        checkNotificationThreshold()
    }
    
    private func checkNotificationThreshold() {
        guard settings.isConfigured else { return }
        let threshold = (24.0 - Double(settings.minWearHours) - 0.5) * 3600.0
        
        if todayNotWornTime >= threshold && !hasNotifiedToday {
            hasNotifiedToday = true
            sendNotification()
        }
    }
    
    private func sendNotification() {
        let content = UNMutableNotificationContent()
        content.title = "快把牙套戴回去！"
        content.body = "今日沒戴牙套的扣打剩下半小時，請儘速戴回去！"
        content.sound = .default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
    
    // MARK: - Actions
    
    func wearAligner() {
        guard !settings.isWearing else { return }
        
        // Commit not worn time
        if settings.removedAt > 0 {
            let removedDate = Date(timeIntervalSince1970: settings.removedAt)
            let timeNotWorn = Date().timeIntervalSince(removedDate)
            
            commitTimeNotWorn(seconds: timeNotWorn)
        }
        
        settings.isWearing = true
        settings.removedAt = 0
        updateDerivedState()
    }
    
    func removeAligner() {
        guard settings.isWearing else { return }
        settings.isWearing = false
        settings.removedAt = Date().timeIntervalSince1970
        updateDerivedState()
    }
    
    private func commitTimeNotWorn(seconds: Double) {
        guard let modelContext = modelContext else { return }
        let todayKey = getTodayString()
        let index = settings.currentAlignerIndex
        
        let descriptor = FetchDescriptor<DailyRecord>(predicate: #Predicate { $0.dateKey == todayKey && $0.alignerIndex == index })
        if let fetched = try? modelContext.fetch(descriptor), let record = fetched.first {
            record.notWornSeconds += max(0, seconds)
        } else {
            let newRecord = DailyRecord(dateKey: todayKey, alignerIndex: index, notWornSeconds: max(0, seconds))
            modelContext.insert(newRecord)
        }
        try? modelContext.save()
        loadChartData(for: selectedAlignerIndex) // refresh chart if viewing current
    }
}
