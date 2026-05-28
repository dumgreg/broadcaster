import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?
    var localSendServer: LocalSendServer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        localSendServer = LocalSendServer()
        localSendServer?.start()
        menuBarController = MenuBarController()
        menuBarController?.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        localSendServer?.stop()
    }
}