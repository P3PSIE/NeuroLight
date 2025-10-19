//
//  NotificationService.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import Foundation
import SwiftUI
import Combine
import UserNotifications
import UIKit

class NotificationService: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()

    @Published var notificationsEnabled = true
    @Published var vibrationEnabled = true

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        requestAuthorization()
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        // Handle notification tap
        completionHandler()
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                self.notificationsEnabled = granted
            }
            if let error = error {
                print("Notification authorization error: \(error)")
            }
        }
    }

    func sendLocalNotification(insight: StatusInsight, fromUser: String = "Someone") {
        guard notificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "NeuroLight Update"
        content.body = "\(fromUser): \(insight.displayText)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // Deliver immediately
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error sending notification: \(error)")
            }
        }

        if vibrationEnabled {
            triggerHapticFeedback()
        }
    }

    func sendInsightNotification(_ insight: StatusInsight, fromUser: String = "You") {
        sendLocalNotification(insight: insight, fromUser: fromUser)
    }

    func sendTestNotification() {
        let testInsight = StatusInsight(
            color: .green,
            emojis: ["😌"],
            reasons: ["Testing notifications"],
            timestamp: Date()
        )
        sendLocalNotification(insight: testInsight, fromUser: "Test User")
    }

    private func triggerHapticFeedback() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    func checkNotificationPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                completion(settings.authorizationStatus == .authorized)
            }
        }
    }
}
