import Foundation
import UserNotifications
import AppKit

class NotificationDisplayService: NSObject {
    static let shared = NotificationDisplayService()

    private var isAuthorized = false

    func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            print("Notification authorization failed: \(error)")
            return false
        }
    }

    func displayNotification(_ data: NotificationData) {
        guard isAuthorized else {
            print("Notifications not authorized")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = data.source.appName
        content.body = "\(data.content.title): \(data.content.body)"
        content.sound = .default
        content.categoryIdentifier = "BROADCASTLY_NOTIFICATION"

        content.userInfo = [
            "dismissKey": data.action.dismissKey,
            "notificationId": data.id
        ]

        let request = UNNotificationRequest(
            identifier: data.id,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to display notification: \(error)")
            }
        }
    }
}

extension NotificationDisplayService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        switch response.actionIdentifier {
        case "CLEAR_ACTION":
            if let dismissKey = userInfo["dismissKey"] as? String {
                print("Notification dismissed: \(dismissKey)")
            }
        default:
            break
        }

        completionHandler()
    }
}
