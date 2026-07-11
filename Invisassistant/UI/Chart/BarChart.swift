import SwiftUI
import Charts

struct ChartSlot: Identifiable {
    let id: Int           // 1-based day index
    let dateKey: String   // YYYY-MM-DD
    let wornHours: Double
    let notWornHours: Double
    let isToday: Bool
    let isFuture: Bool
}

struct BarChart: View {
    @EnvironmentObject var viewModel: HomeViewModel
    
    private func buildSlots() -> [ChartSlot] {
        let duration = viewModel.selectedAlignerDurationDays
        guard duration > 0 else { return [] }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayStr = formatter.string(from: Date())
        let startDate = viewModel.selectedAlignerStartDate ?? Date()
        let secondsPassedToday = Date().timeIntervalSince(Calendar.current.startOfDay(for: Date()))
        
        // Build record lookup by dateKey
        let recordMap: [String: DailyRecord] = Dictionary(
            uniqueKeysWithValues: viewModel.chartRecords.map { ($0.dateKey, $0) }
        )
        
        return (0..<duration).map { offset in
            let date = Calendar.current.date(byAdding: .day, value: offset, to: startDate)!
            let key = formatter.string(from: date)
            let isToday = (key == todayStr)
            let isFuture = (key > todayStr)
            
            let hasRecord = recordMap[key] != nil
            
            let wornHours: Double
            let notWornHours: Double
            
            if isToday && viewModel.selectedAlignerIndex == viewModel.settings.currentAlignerIndex {
                wornHours = viewModel.todayWornTime / 3600.0
                notWornHours = viewModel.todayNotWornTime / 3600.0
            } else {
                let totalHours: Double
                if isToday {
                    totalHours = secondsPassedToday / 3600.0
                } else if isFuture {
                    totalHours = 0.0
                } else {
                    totalHours = hasRecord ? 24.0 : 0.0
                }
                
                let notWornSecs = recordMap[key]?.notWornSeconds ?? 0
                notWornHours = notWornSecs / 3600.0
                wornHours = max(0, totalHours - notWornHours)
            }
            
            return ChartSlot(
                id: offset + 1,
                dateKey: key,
                wornHours: wornHours,
                notWornHours: notWornHours,
                isToday: isToday,
                isFuture: isFuture
            )
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .foregroundColor(.main)
                Text("每副每日佩戴時間")
                    .font(.headline)
                    .fontWeight(.bold)
            }
            
            VStack {
                HStack {
                    Picker("選擇牙套", selection: Binding(
                        get: { viewModel.selectedAlignerIndex },
                        set: { viewModel.loadChartData(for: $0) }
                    )) {
                        ForEach(viewModel.aligners, id: \.index) { aligner in
                            let isWearing = aligner.index == viewModel.settings.currentAlignerIndex
                            Text("第 \(aligner.index) 副\(isWearing ? "（佩戴中）" : "")").tag(aligner.index)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                    )
                    
                    Spacer()
                    
                    let dur = viewModel.selectedAlignerDurationDays
                    Text(dur > 0 ? "共 \(dur) 天" : "--")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding([.horizontal, .top])
                
                let slots = buildSlots()
                let minWear = Double(viewModel.settings.minWearHours)
                
                if slots.isEmpty {
                    VStack {
                        Image(systemName: "chart.bar.xaxis")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text("尚無數據")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    let barWidth: CGFloat = 28
                    GeometryReader { geo in
                        let chartWidth = max(CGFloat(slots.count) * barWidth, geo.size.width)
                        ScrollView(.horizontal, showsIndicators: false) {
                            Chart {
                                ForEach(slots) { slot in
                                    BarMark(
                                        x: .value("Day", "\(slot.id)"),
                                        y: .value("Hours", slot.isFuture ? 0 : slot.wornHours)
                                    )
                                    .foregroundStyle(Color.main)
                                }
                                
                                RuleMark(y: .value("Min Wear", minWear))
                                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                                    .foregroundStyle(Color.notice)
                                    .annotation(position: .top, alignment: .leading) {
                                        Text("")
                                    }
                            }
                            .chartYScale(domain: 0...24)
                            .chartYAxis {
                                AxisMarks(values: [0, 6, 12, 18, 24]) { value in
                                    AxisGridLine()
                                    AxisValueLabel {
                                        if let intValue = value.as(Int.self) {
                                            Text("\(intValue)h")
                                        }
                                    }
                                }
                            }
                            .chartXAxis {
                                AxisMarks { value in
                                    if let label = value.as(String.self) {
                                        AxisValueLabel {
                                            Text(label)
                                                .font(.system(size: 10))
                                        }
                                    }
                                }
                            }
                            .frame(width: chartWidth, height: 250)
                            .padding(.vertical)
                        }
                    }
                    .frame(height: 280)
                    .padding(.horizontal)
                    
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 2).fill(Color.main).frame(width: 12, height: 12)
                            Text("已佩戴").font(.caption)
                        }
                        HStack(spacing: 4) {
                            Rectangle().fill(Color.notice).frame(width: 12, height: 2)
                            Text("標準線 \(Int(minWear))h").font(.caption)
                        }
                        Spacer()
                    }
                    .padding([.horizontal, .bottom])
                }
            }
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
}
