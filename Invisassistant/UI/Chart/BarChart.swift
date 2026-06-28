import SwiftUI
import Charts

struct BarChart: View {
    @EnvironmentObject var viewModel: HomeViewModel
    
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
                    
                    let currentAligner = viewModel.aligners.first(where: { $0.index == viewModel.selectedAlignerIndex })
                    Text("共 \(currentAligner?.durationDays ?? 10) 天")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding([.horizontal, .top])
                
                if viewModel.chartRecords.isEmpty {
                    VStack {
                        Image(systemName: "chart.bar.xaxis")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text("尚無數據")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    let todayStr: String = {
                        let f = DateFormatter()
                        f.dateFormat = "yyyy-MM-dd"
                        return f.string(from: Date())
                    }()
                    let secondsPassedToday = Date().timeIntervalSince(Calendar.current.startOfDay(for: Date()))
                    let minWear = Double(viewModel.settings.minWearHours)
                    
                    Chart {
                        ForEach(Array(viewModel.chartRecords.enumerated()), id: \.offset) { offset, record in
                            let isToday = (record.dateKey == todayStr)
                            let totalHours = isToday ? (secondsPassedToday / 3600.0) : 24.0
                            let notWornHours = record.notWornSeconds / 3600.0
                            let wornHours = max(0, totalHours - notWornHours)
                            let dayIndex = offset + 1
                            
                            BarMark(
                                x: .value("Day", "\(dayIndex)"),
                                y: .value("Hours", wornHours)
                            )
                            .foregroundStyle(Color.main)
                            
                            BarMark(
                                x: .value("Day", "\(dayIndex)"),
                                y: .value("Hours", notWornHours)
                            )
                            .foregroundStyle(Color.clear) // Matches the image where only worn is filled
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
                    .frame(height: 250)
                    .padding()
                    
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 2).fill(Color.main).frame(width: 12, height: 12)
                            Text("已佩戴").font(.caption)
                        }
                        HStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 2).fill(Color.notice).frame(width: 12, height: 12)
                            Text("未佩戴").font(.caption)
                        }
                        HStack(spacing: 4) {
                            Rectangle().fill(Color.tag).frame(width: 12, height: 2)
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
