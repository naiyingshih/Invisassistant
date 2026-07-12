//
//  InvisassistantApp.swift
//  Invisassistant
//
//  Created by NY on 2026/6/25.
//

import SwiftUI
import SwiftData
import UserNotifications

/// Shows notification banners even while the app is in the foreground.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

@main
struct InvisassistantApp: App {
    init() {
        let center = UNUserNotificationCenter.current()
        center.delegate = NotificationDelegate.shared
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(SharedModelContainer.shared.container)
    }
}
