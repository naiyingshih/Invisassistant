import SwiftUI
import SwiftData

// MARK: - Root CalendarView

struct CalendarView: View {
    @StateObject private var vm = CalendarViewModel()
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.secondarySystemBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // ── 各副牙套佩戴時長 card ──
                        AlignerDurationSection(vm: vm)

                        // ── 更換日程與回診 calendar card ──
                        CalendarSection(vm: vm)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("日曆")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            vm.setup(modelContext: modelContext)
        }
        .onTapGesture {
            hideKeyboard()
        }
        // Appointment dialog sheet
        .sheet(isPresented: $vm.showingAppointmentDialog) {
            AppointmentDialog(vm: vm)
                .presentationDetents([.height(280)])
                .presentationDragIndicator(.visible)
        }
    }
}

// MARK: - Aligner Duration Section

private struct AlignerDurationSection: View {
    @ObservedObject var vm: CalendarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section header
            HStack(spacing: 6) {
                Image("icn_tooth")
                    .foregroundColor(Color.main)
                Text("各副牙套佩戴時長")
                    .font(.headline)
                    .fontWeight(.bold)
            }
            .padding(.top, 4)

            // Scrollable list capped at ~3 rows (≈ 3 × 72 pt)
            let listHeight: CGFloat = vm.alignerDurations.count > 3
                ? 3 * 72
                : CGFloat(max(1, vm.alignerDurations.count)) * 72
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(vm.alignerDurations) { dur in
                        AlignerDurationRow(vm: vm, dur: dur)
                    }
                }
                .padding(.bottom, 4)
            }
            .frame(height: listHeight)

            Divider()

            // Add next button
            let atMax = vm.alignerDurations.count >= max(1, vm.totalAligners)
            Button(action: { vm.addNextAligner() }) {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                    Text(atMax
                         ? "新增下一副（\(vm.alignerDurations.count)/\(vm.totalAligners)）"
                         : "新增下一副（\(vm.alignerDurations.count)/\(vm.totalAligners > 0 ? String(vm.totalAligners) : "--")）")
                }
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(atMax ? .secondary : Color.main)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(atMax ? Color.secondary.opacity(0.4) : Color.main.opacity(0.5), lineWidth: 1)
                )
            }
            .disabled(atMax)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 4)
        }
        .padding(16)
        .background(Color(UIColor.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Aligner Duration Row

private struct AlignerDurationRow: View {
    @ObservedObject var vm: CalendarViewModel
    let dur: AlignerDuration

    @FocusState private var focused: Bool

    private var isCurrent: Bool {
        dur.id == SettingsManager.shared.currentAlignerIndex
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Badge circle
            ZStack {
                Circle()
                    .fill(isCurrent ? Color.main : Color.main.opacity(0.15))
                    .frame(width: 30, height: 30)
                Text("\(dur.id)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(isCurrent ? .white : Color.main)
            }

            // Labels
            VStack(alignment: .leading, spacing: 2) {
                Text("第 \(dur.id) 副牙套")
                    .font(.body)
                    .fontWeight(.medium)
                Text(isCurrent ? "佩戴中" : "佩戴時長")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Days input
            VStack(alignment: .leading, spacing: 0) {
                Text("天數")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.leading, 8)
                
                HStack(alignment: .center, spacing: 6) {
                    TextField("--", text: Binding(
                        get: { dur.days },
                        set: { vm.updateDuration(id: dur.id, text: $0) }
                    ))
                    .focused($focused)
                    .keyboardType(.numberPad)
                    .font(.body)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 60)
                    .padding(.leading, 8)
                    
                    Text("天")
                        .font(.body)
                        .foregroundColor(.primary)
                        .padding(.trailing, 8)
                        .padding(.leading, 4)
                }
            }
            .padding(.vertical, 6)
            .background(Color(UIColor.systemGray6))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(focused ? Color.main.opacity(0.6) : Color.clear, lineWidth: 1.5)
            )
        }
        .padding(8)
        .background(Color(UIColor.systemGray6).opacity(0.5))
        .cornerRadius(12)
    }
}

// MARK: - Calendar Section

private struct CalendarSection: View {
    @ObservedObject var vm: CalendarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section header
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .foregroundColor(Color.main)
                Text("更換日程與回診")
                    .font(.headline)
                    .fontWeight(.bold)
            }
            .padding(.top, 4)

            MonthCalendar(vm: vm)
        }
        .padding(16)
        .background(Color(UIColor.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Month Calendar

private struct MonthCalendar: View {
    @ObservedObject var vm: CalendarViewModel

    private let monthNames = ["1月","2月","3月","4月","5月","6月","7月","8月","9月","10月","11月","12月"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        VStack(spacing: 8) {
            // Month header
            HStack {
                Button(action: { vm.previousMonth() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                }

                Spacer()

                Text("\(String(format: "%d", vm.displayYear)) 年 \(monthNames[vm.displayMonth])")
                    .font(.system(size: 16, weight: .semibold))

                Spacer()

                Button(action: { vm.nextMonth() }) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                }
            }
            .padding(.bottom, 4)

            // Weekday labels
            HStack(spacing: 0) {
                ForEach(vm.weekdayLabels, id: \.self) { label in
                    Text(label)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Day cells
            let cells = vm.monthCells()
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, key in
                    if let key = key {
                        CalendarDayCell(
                            dateKey: key,
                            isToday: key == vm.todayKey,
                            changeNumber: vm.changeDateMap[key],
                            appointmentTime: vm.appointments[key]
                        ) {
                            vm.openAppointmentDialog(for: key)
                        }
                    } else {
                        Color.clear
                            .frame(height: 60)
                    }
                }
            }

            // Legend
            HStack(spacing: 20) {
                HStack(spacing: 6) {
                    changeCircle(number: "#", size: 18)
                    Text("更換牙套日")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                HStack(spacing: 6) {
                    Image(systemName: "cross.case.fill")
                        .font(.system(size: 14))
                        .foregroundColor(Color.main)
                    Text("回診日")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 8)
        }
    }

    private func changeCircle(number: String, size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color.main)
                .frame(width: size, height: size)
            Text(number)
                .font(.system(size: size * 0.5, weight: .bold))
                .foregroundColor(.white)
        }
    }
}

// MARK: - Calendar Day Cell

private struct CalendarDayCell: View {
    let dateKey: String
    let isToday: Bool
    let changeNumber: Int?
    let appointmentTime: String?
    let onTap: () -> Void

    private var dayNumber: Int {
        Int(dateKey.split(separator: "-").last ?? "0") ?? 0
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
                // Day number + optional appointment overlay
                ZStack {
                    if isToday {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.main.opacity(0.12))
                    }
                    Text("\(dayNumber)")
                        .font(.system(size: 14, weight: isToday ? .bold : .regular))
                        .foregroundColor(isToday ? Color.main : .primary)

                    // Appointment icon overlaid on the date
                    if appointmentTime != nil {
                        Image(systemName: "cross.case.fill")
                            .font(.system(size: 24))
                            .foregroundColor(Color.notice)
                            .opacity(0.5)
                    }
                }
                .frame(height: 26)

                // Time label right below the date
                if let time = appointmentTime {
                    Text(time)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color.notice)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                } else {
                    Color.clear.frame(height: 14)
                }

                // Change circle
                if let num = changeNumber {
                    ZStack {
                        Circle()
                            .fill(Color.main)
                            .frame(width: 22, height: 22)
                        Text("\(num)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    }
                } else {
                    Color.clear.frame(width: 22, height: 22)
                }
            }
            .frame(height: 70)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Appointment Dialog

private struct AppointmentDialog: View {
    @ObservedObject var vm: CalendarViewModel

    private let hours = Array(0..<24)
    private let minutes = [0, 15, 30, 45]

    var body: some View {
        VStack(spacing: 20) {
            // Title
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(vm.selectedDateKey.flatMap { vm.appointments[$0] } != nil ? "修改回診日" : "新增回診日")
                        .font(.headline)
                        .fontWeight(.bold)
                    if let key = vm.selectedDateKey {
                        Text(formattedDate(key))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                Button(action: { vm.cancelDialog() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)

            // Time picker row
            HStack(spacing: 16) {
                // Hour picker
                VStack(alignment: .leading, spacing: 4) {
                    Text("時")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("時", selection: $vm.appointmentHour) {
                        ForEach(hours, id: \.self) { h in
                            Text(String(format: "%02d", h)).tag(h)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 80)
                    .clipped()
                }
                .frame(maxWidth: .infinity)
                .padding(8)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(10)

                Text(":")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)

                // Minute picker
                VStack(alignment: .leading, spacing: 4) {
                    Text("分")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("分", selection: $vm.appointmentMinute) {
                        ForEach(minutes, id: \.self) { m in
                            Text(String(format: "%02d", m)).tag(m)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 80)
                    .clipped()
                }
                .frame(maxWidth: .infinity)
                .padding(8)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(10)
            }
            .padding(.horizontal, 20)

            // Buttons
            let hasExisting = vm.selectedDateKey.flatMap { vm.appointments[$0] } != nil
            if hasExisting {
                HStack(spacing: 12) {
                    Button(action: { vm.removeAppointment() }) {
                        Text("取消回診")
                            .font(.headline)
                            .foregroundColor(Color.notice)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.notice.opacity(0.2))
                            .cornerRadius(14)
                    }
                    Button(action: { vm.confirmAppointment() }) {
                        Text("確認")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.main)
                            .cornerRadius(14)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            } else {
                Button(action: { vm.confirmAppointment() }) {
                    Text("確認")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.main)
                        .cornerRadius(14)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(Color(UIColor.systemBackground))
        .cornerRadius(24)
    }

    private func formattedDate(_ key: String) -> String {
        let parts = key.split(separator: "-")
        guard parts.count == 3,
              let m = Int(parts[1]),
              let d = Int(parts[2]) else { return key }
        return "\(parts[0]) 年 \(m) 月 \(d) 日 · 請選擇回診時間"
    }
}
