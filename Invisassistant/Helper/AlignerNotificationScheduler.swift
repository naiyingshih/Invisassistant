import Foundation
import SwiftData
import UserNotifications

/// 以「預約觸發」的本地通知來排程「快把牙套戴回去」的提醒，
/// 由主 App 與 Widget Extension 共用。
@MainActor
enum AlignerNotificationScheduler {
    private static let requestIdentifier = "aligner-quota-warning"

    /// 在拿下牙套時呼叫（不論從 App 或 Widget），或在牙套未配戴期間
    /// 修改設定後呼叫。會排程一則一次性通知，觸發時間為今日未戴時間
    /// 達到警告門檻的那一刻（扣打剩下 30 分鐘）。
    static func scheduleQuotaWarning(removedAt: Date, now: Date = Date()) {
        let settings = SettingsManager.shared
        guard settings.isConfigured else { return }

        let calendar = Calendar.current
        let threshold = (24.0 - Double(settings.minWearHours) - 0.5) * 3600.0

        // 今日未戴時間 = 已寫入的紀錄 + 拿下牙套後即時累計的時間
        // 即時累計的部分只從今天 0 點開始計算。
        let startOfDay = calendar.startOfDay(for: now)
        let effectiveRemovedAt = max(removedAt, startOfDay)
        let remaining = threshold - committedNotWornSeconds(on: now)
        var fireDate = effectiveRemovedAt.addingTimeInterval(remaining)

        let startOfNextDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        if fireDate >= startOfNextDay {
            fireDate = startOfNextDay.addingTimeInterval(threshold)
        }

        let content = UNMutableNotificationContent()
        content.title = "快把牙套戴回去！"
        content.body = "今日沒戴牙套的扣打剩下半小時，請儘速戴回去！"
        content.sound = .default

        let interval = max(fireDate.timeIntervalSince(now), 1)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: requestIdentifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    /// 在牙套戴回去時清除推播
    static func cancelQuotaWarning() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [requestIdentifier])
    }

    /// 設定變更後，若牙套目前未配戴，重新計算並排程提醒
    static func rescheduleIfNeeded() {
        let settings = SettingsManager.shared
        guard !settings.isWearing, settings.removedAt > 0 else { return }
        scheduleQuotaWarning(removedAt: Date(timeIntervalSince1970: settings.removedAt))
    }

    private static func committedNotWornSeconds(on date: Date) -> Double {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateKey = formatter.string(from: date)
        let index = SettingsManager.shared.currentAlignerIndex

        let modelContext = SharedModelContainer.shared.container.mainContext
        let descriptor = FetchDescriptor<DailyRecord>(
            predicate: #Predicate { $0.dateKey == dateKey && $0.alignerIndex == index }
        )
        return (try? modelContext.fetch(descriptor))?.first?.notWornSeconds ?? 0
    }
}
