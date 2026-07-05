import WidgetKit
import SwiftUI
import SwiftData
import AppIntents

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), configuration: ConfigurationAppIntent(), isWearing: true, todayNotWornTime: 0, removedAt: 0, minWearHours: 22)
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        await getEntry(for: configuration, date: Date())
    }
    
    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let entry = await getEntry(for: configuration, date: Date())
        
        // Refresh every hour or so, but interactive buttons will trigger immediate refresh
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }
    
    @MainActor
    private func getEntry(for configuration: ConfigurationAppIntent, date: Date) -> SimpleEntry {
        let store = SettingsManager.store
        let isWearing = store.object(forKey: "isWearing") as? Bool ?? true
        let removedAt = store.double(forKey: "removedAt")
        let minWearHours = store.integer(forKey: "minWearHours") == 0 ? 22 : store.integer(forKey: "minWearHours")
        
        let index = store.object(forKey: "currentAlignerIndex") as? Int ?? 1
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateKey = formatter.string(from: date)
        
        let modelContext = SharedModelContainer.shared.container.mainContext
        let descriptor = FetchDescriptor<DailyRecord>(predicate: #Predicate { $0.dateKey == dateKey && $0.alignerIndex == index })
        var notWorn = 0.0
        if let fetched = try? modelContext.fetch(descriptor), let record = fetched.first {
            notWorn = record.notWornSeconds
        }
        
        return SimpleEntry(date: date, configuration: configuration, isWearing: isWearing, todayNotWornTime: notWorn, removedAt: removedAt, minWearHours: minWearHours)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let configuration: ConfigurationAppIntent
    let isWearing: Bool
    let todayNotWornTime: Double
    let removedAt: Double
    let minWearHours: Int
}

struct InvisassistantWidgetEntryView : View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var widgetFamily

    var body: some View {
        VStack(spacing: 12) {
            // Top Section
            VStack(spacing: 4) {
                Text("今日沒戴牙套的時間")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 4) {
                    Text("剩餘")
                    timerView
                }
                .font(.title2.bold())
                .foregroundColor(remainingSeconds <= 0 ? .red : .primary)
            }
            
            // Buttons Section
            HStack(spacing: 12) {
                Button(intent: RemoveAlignerIntent()) {
                    HStack(spacing: 4) {
                        Image(systemName: "minus.circle")
                        Text("牙套拿下來了")
                    }
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(entry.isWearing ? Color(red: 0xBC/255.0, green: 0xD5/255.0, blue: 0xE3/255.0) : Color.gray.opacity(0.2))
                    .foregroundColor(entry.isWearing ? Color(red: 0x30/255.0, green: 0x6A/255.0, blue: 0x87/255.0) : .gray)
                    .cornerRadius(25)
                }
                .buttonStyle(.plain)
                .disabled(!entry.isWearing)
                
                Button(intent: WearAlignerIntent()) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle")
                        Text("牙套戴回去了")
                    }
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(!entry.isWearing ? Color(red: 0xBC/255.0, green: 0xD5/255.0, blue: 0xE3/255.0) : Color.gray.opacity(0.2))
                    .foregroundColor(!entry.isWearing ? Color(red: 0x30/255.0, green: 0x6A/255.0, blue: 0x87/255.0) : .gray)
                    .cornerRadius(25)
                }
                .buttonStyle(.plain)
                .disabled(entry.isWearing)
            }
        }
        .containerBackground(for: .widget) {
            Color(UIColor.systemBackground)
        }
    }
    
    // Calculate remaining seconds
    var remainingSeconds: Double {
        let allowedNotWorn = Double(24 - entry.minWearHours) * 3600
        var totalNotWorn = entry.todayNotWornTime
        
        if !entry.isWearing, entry.removedAt > 0 {
            let removedDate = Date(timeIntervalSince1970: entry.removedAt)
            let startOfDay = Calendar.current.startOfDay(for: Date())
            let effectiveRemovedDate = max(removedDate, startOfDay)
            totalNotWorn += Date().timeIntervalSince(effectiveRemovedDate)
        }
        
        return allowedNotWorn - totalNotWorn
    }
    
    @ViewBuilder
    var timerView: some View {
        let allowedNotWorn = Double(24 - entry.minWearHours) * 3600
        let baseNotWorn = entry.todayNotWornTime
        
        if entry.isWearing {
            // Static time left
            let remaining = allowedNotWorn - baseNotWorn
            if remaining <= 0 {
                Text("0 時 0 分")
            } else {
                let hours = Int(remaining) / 3600
                let mins = (Int(remaining) % 3600) / 60
                Text("\(hours) 時 \(mins) 分")
            }
        } else {
            // Dynamic countdown
            let startOfDay = Calendar.current.startOfDay(for: Date())
            let effectiveRemovedDate = max(Date(timeIntervalSince1970: entry.removedAt), startOfDay)
            
            // Already accumulated before this removed session
            let remainingBeforeCurrentSession = allowedNotWorn - baseNotWorn
            
            // The time when remaining becomes 0
            let targetDate = effectiveRemovedDate.addingTimeInterval(remainingBeforeCurrentSession)
            
            if targetDate <= Date() {
                Text("0 時 0 分")
            } else {
                Text(timerInterval: Date()...targetDate, countsDown: true)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

struct InvisassistantWidget: Widget {
    let kind: String = "InvisassistantWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            InvisassistantWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("牙套助手")
        .description("快速記錄牙套配戴與取下時間，並查看今日剩餘未戴額度。")
        .supportedFamilies([.systemMedium])
    }
}
