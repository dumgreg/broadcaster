import Foundation

struct NotificationData: Codable {
    let type: String
    let version: Int
    let timestamp: Int
    let id: String
    let source: NotificationSource
    let content: NotificationContent
    let action: NotificationAction

    struct NotificationSource: Codable {
        let appName: String
        let package: String
        let iconBase64: String?
    }

    struct NotificationContent: Codable {
        let title: String
        let body: String
        let priority: String
        let category: String?
    }

    struct NotificationAction: Codable {
        let dismissKey: String
        let replySupported: Bool
    }
}
