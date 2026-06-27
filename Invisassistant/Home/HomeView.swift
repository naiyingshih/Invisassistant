import SwiftUI
import Charts
import SwiftData

struct HomeView: View {
    @EnvironmentObject var viewModel: HomeViewModel
    @State private var showingSettings = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.secondarySystemBackground).ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        if !viewModel.settings.isConfigured {
                            unconfiguredStateView
                        } else {
                            dashboardView
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("")
            .navigationBarItems(trailing: Button(action: {
                showingSettings = true
            }) {
                Image(systemName: "gearshape.fill")
                    .foregroundColor(.primary)
            })
            .sheet(isPresented: $showingSettings) {
                SettingsView()
                    .environmentObject(viewModel)
            }
        }
    }
    
    private var unconfiguredStateView: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "info.circle")
                Text("請先填寫牙套配戴資訊，才能開始追蹤每日佩戴時間。")
                    .font(.subheadline)
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(8)
            
            VStack(spacing: 12) {
                Image(systemName: "mouth")
                    .font(.largeTitle)
                    .foregroundColor(.gray)
                Text("尚未設定療程")
                    .font(.title3)
                    .fontWeight(.bold)
                Text("設定開始日期、牙套數量與每日最低配戴時數。")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                Button(action: {
                    showingSettings = true
                }) {
                    Text("前往設定")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 8)
            }
            .padding()
            .background(Color.main)
            .cornerRadius(12)
        }
    }
    
    private var dashboardView: some View {
        VStack(spacing: 24) {
            // 1. Daily Donuts
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(Color.main)
                    Text("今日佩戴狀況")
                        .font(.headline)
                        .fontWeight(.bold)
                }
                
                let secondsInDay: Double = 86400
                HStack(spacing: 16) {
                    DonutView(
                        fraction: viewModel.todayWornTime / secondsInDay,
                        color: .main,
                        centerText: formatHM(seconds: viewModel.todayWornTime),
                        centerCaption: "已戴",
                        label: "今日已戴時間"
                    )
                    .frame(maxWidth: .infinity)
                    .background(Color(UIColor.systemGray6))
                    .cornerRadius(16)
                    
                    DonutView(
                        fraction: viewModel.todayNotWornTime / secondsInDay,
                        color: .notice,
                        centerText: formatHM(seconds: viewModel.todayNotWornTime),
                        centerCaption: "未戴",
                        label: "今日未戴時間"
                    )
                    .frame(maxWidth: .infinity)
                    .background(Color.background)
                    .cornerRadius(16)
                }
            }
            
            // 2. Status Pill
            HStack {
                Image(systemName: viewModel.settings.isWearing ? "checkmark.circle" : "timer")
                Text(viewModel.settings.isWearing ? "牙套配戴中" : "未戴・計時中")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Color.tag)
            .foregroundColor(.main)
            .cornerRadius(20)
            
            // 3. Action Buttons
            HStack(spacing: 16) {
                Button(action: {
                    viewModel.removeAligner()
                }) {
                    HStack {
                        Image(systemName: "minus.circle")
                        Text("牙套拿下來了")
                            .bold()
                    }
                }
                .buttonStyle(PrimaryButtonStyle(isActive: viewModel.settings.isWearing ? true : false))
                
                Button(action: {
                    viewModel.wearAligner()
                }) {
                    HStack {
                        Image(systemName: "checkmark.circle")
                        Text("牙套戴回去了")
                            .bold()
                    }
                }
                .buttonStyle(PrimaryButtonStyle(isActive: viewModel.settings.isWearing ? false : true))
            }
            
            // 4. Bar Chart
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
    
    private func formatHM(seconds: Double) -> String {
        let total = max(0, Int(seconds))
        let h = total / 3600
        let m = (total % 3600) / 60
        return String(format: "%d時%02d分", h, m)
    }
}
