import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?
    var localSendServer: LocalSendServer?
    var notificationDisplayService: NotificationDisplayService?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize notification display service
        notificationDisplayService = NotificationDisplayService.shared

        // Request notification authorization
        Task {
            let granted = await notificationDisplayService?.requestAuthorization() ?? false
            print("Notification authorization: \(granted)")
        }

        // Initialize LocalSend server
        localSendServer = LocalSendServer()
        localSendServer?.delegate = self
        localSendServer?.start()

        // Initialize menu bar
        menuBarController = MenuBarController()
        menuBarController?.show()

        print("Broadcastly started - listening on port 53317")
    }

    func applicationWillTerminate(_ notification: Notification) {
        localSendServer?.stop()
        print("Broadcastly stopped")
    }
}

extension AppDelegate: LocalSendServerDelegate {
    func localSendServer(_ server: LocalSendServer, didReceiveNotification notification: NotificationData) {
        print("Received notification from \(notification.source.appName): \(notification.content.title)")
        notificationDisplayService?.displayNotification(notification)
    }
}
