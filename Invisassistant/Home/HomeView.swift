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
            .onAppear {
                viewModel.refreshData()
            }
        }
    }
    
    // MARK: - SubViews
    
    /// 未設定畫面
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
                Image("icn_tooth")
                    .font(.largeTitle)
                    .foregroundColor(.white)
                Text("尚未設定療程")
                    .font(.title3)
                    .fontWeight(.bold)
                Text("設定開始日期、牙套數量與每日最低配戴時數。")
                    .font(.subheadline)
                    .foregroundColor(.background)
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
    
    /// 佩戴時間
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
            BarChart()
        }
    }
    
    /// 時間格式
    private func formatHM(seconds: Double) -> String {
        let total = max(0, Int(seconds))
        let h = total / 3600
        let m = (total % 3600) / 60
        return String(format: "%d時%02d分", h, m)
    }
}
