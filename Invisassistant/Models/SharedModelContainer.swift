import Foundation
import SwiftData

@MainActor
class SharedModelContainer {
    static let shared = SharedModelContainer()
    
    let container: ModelContainer
    
    private init() {
        let schema = Schema([
            AlignerInfo.self, DailyRecord.self, AppointmentRecord.self
        ])
        let appGroupID = "group.com.naiyingshih.Invisassistant"
        
        guard let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            fatalError("Cannot access App Group: \(appGroupID)")
        }
        
        let storeURL = groupURL.appendingPathComponent("Invisassistant.sqlite")
        
        let modelConfiguration = ModelConfiguration(schema: schema, url: storeURL)
        do {
            container = try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }
}
