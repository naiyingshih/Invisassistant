import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var viewModel: HomeViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var startDate = Date()
    @State private var totalAligners: String = "10"
    @State private var minWearHours: String = "20"
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("療程設定")) {
                    DatePicker("開始戴牙套日期", selection: $startDate, displayedComponents: .date)
                    
                    HStack {
                        Text("共幾副牙套")
                        Spacer()
                        TextField("副", text: $totalAligners)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("每天最少需戴時長")
                        Spacer()
                        TextField("小時", text: $minWearHours)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .onTapGesture {
                hideKeyboard()
            }
            .navigationTitle("設定")
            .navigationBarItems(
                leading: Button("取消") {
                    dismiss()
                },
                trailing: Button("儲存") {
                    saveSettings()
                }
            )
            .alert(isPresented: $showingAlert) {
                Alert(title: Text("錯誤"), message: Text(alertMessage), dismissButton: .default(Text("確定")))
            }
            .onAppear {
                let settings = viewModel.settings
                if settings.isConfigured {
                    self.startDate = Date(timeIntervalSince1970: settings.startDate)
                    self.totalAligners = String(settings.totalAligners)
                    self.minWearHours = String(settings.minWearHours)
                }
            }
        }
    }
    
    private func saveSettings() {
        guard let aligners = Int(totalAligners), aligners > 0 else {
            alertMessage = "請輸入有效的牙套總數。"
            showingAlert = true
            return
        }
        
        guard let hours = Int(minWearHours), hours >= 0, hours <= 24 else {
            alertMessage = "每天最少需戴時長必須在 0 到 24 之間。"
            showingAlert = true
            return
        }
        
        // Request Notification Permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            // Handle permission if needed
        }
        
        viewModel.settings.saveSettings(startDate: startDate, totalAligners: aligners, minWearHours: hours)
        dismiss()
    }
}
