import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var store: TodoStore!
    private var notchController: NotchController!
    private var menuBarController: MenuBarController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = TodoStore()
        NSApp.setActivationPolicy(store.preferences.showInDock ? .regular : .accessory)

        notchController = NotchController(store: store)
        notchController.setupPanel()
        menuBarController = MenuBarController(store: store, notchController: notchController)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersDidChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        menuBarController.openPrimaryInterface()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.save()
        notchController.teardown()
    }

    @objc private func screenParametersDidChange() {
        notchController.refreshScreenMetrics()
    }
}
