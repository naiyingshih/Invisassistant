import Foundation
import Combine
import SwiftData
import UserNotifications
import WidgetKit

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
    
    func refreshData() {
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
        
        // Recompute which aligner is active today from date + durations
        computeCurrentAlignerIndex()
        
        if !aligners.contains(where: { $0.index == selectedAlignerIndex }) {
            selectedAlignerIndex = settings.currentAlignerIndex
        }
        loadChartData(for: selectedAlignerIndex)
    }
    
    /// Walk startDate + per-aligner durations to find which aligner is active today,
    /// then persist it to settings.currentAlignerIndex.
    private func computeCurrentAlignerIndex() {
        guard settings.isConfigured, !aligners.isEmpty else { return }
        let startDate = Date(timeIntervalSince1970: settings.startDate)
        let today = Calendar.current.startOfDay(for: Date())
        var cursor = Calendar.current.startOfDay(for: startDate)
        let sorted = aligners.sorted(by: { $0.index < $1.index })
        
        for (i, aligner) in sorted.enumerated() {
            let duration = max(1, aligner.durationDays)
            let end = Calendar.current.date(byAdding: .day, value: duration, to: cursor)!
            if today < end || i == sorted.count - 1 {
                settings.currentAlignerIndex = aligner.index
                return
            }
            cursor = end
        }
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
    
    /// The planned duration (days) for the currently selected aligner.
    var selectedAlignerDurationDays: Int {
        aligners.first(where: { $0.index == selectedAlignerIndex })?.durationDays ?? 0
    }
    
    /// The start date of the currently selected aligner (computed from startDate + prior durations).
    var selectedAlignerStartDate: Date? {
        guard settings.isConfigured else { return nil }
        let sorted = aligners.sorted(by: { $0.index < $1.index })
        var cursor = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: settings.startDate))
        for aligner in sorted {
            if aligner.index == selectedAlignerIndex { return cursor }
            cursor = Calendar.current.date(byAdding: .day, value: max(1, aligner.durationDays), to: cursor)!
        }
        return nil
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
            let startOfDay = Calendar.current.startOfDay(for: Date())
            let effectiveRemovedDate = max(removedDate, startOfDay)
            let secondsSinceRemoved = Date().timeIntervalSince(effectiveRemovedDate)
            notWorn += max(0, secondsSinceRemoved)
        }
        todayNotWornTime = notWorn
        
        let secondsPassedToday = Date().timeIntervalSince(Calendar.current.startOfDay(for: Date()))
        
        if todayRecord == nil && !settings.isWearing && settings.removedAt == 0 {
            todayWornTime = 0
            todayNotWornTime = 0
        } else {
            todayWornTime = max(0, secondsPassedToday - todayNotWornTime)
        }
        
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
            let now = Date()
            
            commitCrossDayTimeNotWorn(from: removedDate, to: now)
        }
        
        settings.isWearing = true
        settings.removedAt = 0
        updateDerivedState()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func removeAligner() {
        guard settings.isWearing else { return }
        settings.isWearing = false
        settings.removedAt = Date().timeIntervalSince1970
        updateDerivedState()
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    private func commitCrossDayTimeNotWorn(from startDate: Date, to endDate: Date) {
        guard let modelContext = modelContext else { return }
        let index = settings.currentAlignerIndex
        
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
        loadChartData(for: selectedAlignerIndex) // refresh chart if viewing current
    }
}
