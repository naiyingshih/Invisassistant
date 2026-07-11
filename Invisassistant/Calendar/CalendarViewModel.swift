import Foundation
import SwiftData
import Combine

// MARK: - Supporting Types

struct AlignerDuration: Identifiable {
    let id: Int        // 1-based index
    var days: String   // raw text field value
}

struct AlignerChangeEvent {
    let alignerNumber: Int // 1-based label shown in circle
    let dateKey: String    // YYYY-MM-DD
}

// MARK: - CalendarViewModel

@MainActor
class CalendarViewModel: ObservableObject {

    // MARK: Aligner Duration Cards
    @Published var alignerDurations: [AlignerDuration] = []

    // MARK: Calendar State
    @Published var displayYear: Int
    @Published var displayMonth: Int  // 0-indexed

    // MARK: Appointment Dialog
    @Published var showingAppointmentDialog = false
    @Published var selectedDateKey: String? = nil
    @Published var appointmentHour: Int = 10
    @Published var appointmentMinute: Int = 0

    // MARK: Stored appointments (date key → "HH:mm")
    @Published var appointments: [String: String] = [:]

    // MARK: Derived
    /// Maps YYYY-MM-DD → aligner number (1-based) for change circles on calendar.
    @Published var changeDateMap: [String: Int] = [:]

    // MARK: Private
    private var modelContext: ModelContext?
    private var settings: SettingsManager { SettingsManager.shared }

    // MARK: Init
    init() {
        let now = Date()
        let cal = Calendar.current
        displayYear = cal.component(.year, from: now)
        displayMonth = cal.component(.month, from: now) - 1  // 0-indexed
    }

    // MARK: Setup
    func setup(modelContext: ModelContext) {
        self.modelContext = modelContext
        fetchAlignerDurations()
        fetchAppointments()
        recomputeChangeDates()
    }

    // MARK: - Aligner Durations

    var totalAligners: Int { settings.totalAligners }

    func fetchAlignerDurations() {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<AlignerInfo>(sortBy: [SortDescriptor(\.index)])
        let fetched = (try? ctx.fetch(descriptor)) ?? []

        // Build UI list from persisted AlignerInfo objects
        alignerDurations = fetched.map { AlignerDuration(id: $0.index, days: String($0.durationDays)) }

        // If nothing was saved yet, show one default row
        if alignerDurations.isEmpty {
            alignerDurations = [AlignerDuration(id: 1, days: "")]
        }
    }

    func updateDuration(id: Int, text: String) {
        guard let idx = alignerDurations.firstIndex(where: { $0.id == id }) else { return }
        alignerDurations[idx].days = text
        persistDurations()
        recomputeChangeDates()
    }

    func addNextAligner() {
        guard alignerDurations.count < max(1, totalAligners) else { return }
        let nextId = (alignerDurations.last?.id ?? 0) + 1
        alignerDurations.append(AlignerDuration(id: nextId, days: ""))
        persistDurations()
    }

    private func persistDurations() {
        guard let ctx = modelContext else { return }
        for dur in alignerDurations {
            let id = dur.id
            let days = Int(dur.days) ?? 0
            let descriptor = FetchDescriptor<AlignerInfo>(predicate: #Predicate { $0.index == id })
            if let existing = (try? ctx.fetch(descriptor))?.first {
                existing.durationDays = days
            } else {
                ctx.insert(AlignerInfo(index: id, durationDays: days))
            }
        }
        try? ctx.save()
    }

    // MARK: - Change Date Computation

    func recomputeChangeDates() {
        guard settings.isConfigured else {
            changeDateMap = [:]
            return
        }
        let startTs = settings.startDate
        let startDate = Date(timeIntervalSince1970: startTs)
        var map: [String: Int] = [:]
        var cursor = startDate

        for dur in alignerDurations {
            guard let days = Int(dur.days), days > 0 else { break }
            // Mark start of this aligner
            map[dateKey(cursor)] = dur.id
            // Advance cursor by duration
            cursor = Calendar.current.date(byAdding: .day, value: days, to: cursor) ?? cursor
        }
        changeDateMap = map
    }

    // MARK: - Month Navigation

    func previousMonth() {
        if displayMonth == 0 {
            displayMonth = 11
            displayYear -= 1
        } else {
            displayMonth -= 1
        }
    }

    func nextMonth() {
        if displayMonth == 11 {
            displayMonth = 0
            displayYear += 1
        } else {
            displayMonth += 1
        }
    }

    // MARK: - Calendar Grid

    var weekdayLabels: [String] { ["日", "一", "二", "三", "四", "五", "六"] }

    /// Returns a flat array of optional date keys (nil = empty cell) for the month grid.
    func monthCells() -> [String?] {
        let cal = Calendar.current
        let first = DateComponents(calendar: cal, year: displayYear, month: displayMonth + 1, day: 1).date!
        let startWeekday = cal.component(.weekday, from: first) - 1  // 0 = Sun
        let daysInMonth = cal.range(of: .day, in: .month, for: first)!.count

        var cells: [String?] = Array(repeating: nil, count: startWeekday)
        for d in 1...daysInMonth {
            let date = DateComponents(calendar: cal, year: displayYear, month: displayMonth + 1, day: d).date!
            cells.append(dateKey(date))
        }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    var todayKey: String { dateKey(Date()) }

    // MARK: - Appointment Dialog

    func openAppointmentDialog(for dateKey: String) {
        selectedDateKey = dateKey
        if let existing = appointments[dateKey] {
            let parts = existing.split(separator: ":").map { Int($0) ?? 0 }
            appointmentHour = parts.first ?? 10
            appointmentMinute = parts.count > 1 ? parts[1] : 0
        } else {
            appointmentHour = 10
            appointmentMinute = 0
        }
        showingAppointmentDialog = true
    }

    func confirmAppointment() {
        guard let key = selectedDateKey else { return }
        let time = String(format: "%02d:%02d", appointmentHour, appointmentMinute)
        appointments[key] = time
        persistAppointment(dateKey: key, time: time)
        showingAppointmentDialog = false
    }

    func cancelDialog() {
        showingAppointmentDialog = false
    }

    func removeAppointment() {
        guard let key = selectedDateKey else { return }
        appointments.removeValue(forKey: key)
        deleteAppointment(dateKey: key)
        showingAppointmentDialog = false
    }

    // MARK: - Appointment Persistence

    private func fetchAppointments() {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<AppointmentRecord>()
        let records = (try? ctx.fetch(descriptor)) ?? []
        appointments = Dictionary(uniqueKeysWithValues: records.map { ($0.dateKey, $0.time) })
    }

    private func persistAppointment(dateKey: String, time: String) {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<AppointmentRecord>(predicate: #Predicate { $0.dateKey == dateKey })
        if let existing = (try? ctx.fetch(descriptor))?.first {
            existing.time = time
        } else {
            ctx.insert(AppointmentRecord(dateKey: dateKey, time: time))
        }
        try? ctx.save()
    }

    private func deleteAppointment(dateKey: String) {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<AppointmentRecord>(predicate: #Predicate { $0.dateKey == dateKey })
        if let existing = (try? ctx.fetch(descriptor))?.first {
            ctx.delete(existing)
            try? ctx.save()
        }
    }

    // MARK: - Helpers

    private func dateKey(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
