import AppKit
import SwiftUI

@MainActor
final class MenuBarController: NSObject, NSPopoverDelegate {
    private let store: TodoStore
    private let notchController: NotchController
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var popoverOpenSettingsToken: Int = 0

    private var globalClickMonitor: Any?
    private var localKeyMonitor: Any?
    private var resignActiveObserver: NSObjectProtocol?
    private var activeSpaceObserver: NSObjectProtocol?

    init(store: TodoStore, notchController: NotchController) {
        self.store = store
        self.notchController = notchController
        super.init()
        setupStatusItem()
        setupPopover()
        applyDockPolicy()
        applyPopoverAppearance()
        observeStateUpdates()
        observeAppDeactivation()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }

        button.target = self
        button.action = #selector(handleStatusBarClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateButtonAppearance()
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.delegate = self
        popover.contentSize = NSSize(width: 392, height: 510)
        popover.behavior = .transient
        popover.animates = true
        refreshPopoverContent(openSettings: false)
    }

    private func refreshPopoverContent(openSettings: Bool) {
        let view = TodoPanelContentView(
            store: store,
            isPinned: .constant(false),
            focusQuickAddToken: 0,
            openSettingsToken: openSettings ? popoverOpenSettingsToken : 0,
            showsNotchChrome: false,
            onClose: { [weak self] in
                self?.closePopover()
            }
        )
        popover.contentViewController = NSHostingController(rootView: view)
        applyPopoverAppearance()
    }

    private func applyPopoverAppearance() {
        let resolvedAppearance = NSAppearance(named: store.resolvedColorScheme == .dark ? .darkAqua : .aqua)
        NSApp.appearance = store.preferences.theme.nsAppearance
        popover.appearance = resolvedAppearance
        popover.contentViewController?.view.window?.appearance = resolvedAppearance
    }

    private func observeStateUpdates() {
        withObservationTracking {
            _ = store.totalIncompleteCount
            _ = store.preferences.showBadgeCountInMenuBar
            _ = store.preferences.displayMode
            _ = store.preferences.showNotchPill
            _ = store.preferences.showInDock
            _ = store.preferences.theme
            _ = store.systemIsDark
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateButtonAppearance()
                self.notchController.applyVisibilityPreference()
                self.applyDockPolicy()
                self.applyPopoverAppearance()
                self.observeStateUpdates()
            }
        }
    }

    private func observeAppDeactivation() {
        resignActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.popover.isShown, NSApp.modalWindow == nil else { return }
                self.closePopover()
            }
        }

        activeSpaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.popover.isShown else { return }
                self.closePopover()
            }
        }
    }

    private func startPopoverDismissMonitors() {
        stopPopoverDismissMonitors()

        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.popover.isShown, NSApp.modalWindow == nil else { return }
                let mouseLoc = NSEvent.mouseLocation
                // Do not dismiss if clicking inside any of our own visible child popovers/menus
                let clickedOwnWindow = NSApp.windows.contains { window in
                    window.isVisible && window.frame.contains(mouseLoc)
                }
                if !clickedOwnWindow {
                    self.closePopover()
                }
            }
        }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            let isEscape = event.keyCode == 53
            let handled = MainActor.assumeIsolated { () -> Bool in
                guard let self, self.popover.isShown, NSApp.modalWindow == nil, isEscape else { return false }
                self.closePopover()
                return true
            }
            return handled ? nil : event
        }
    }

    private func stopPopoverDismissMonitors() {
        if let globalClickMonitor {
            NSEvent.removeMonitor(globalClickMonitor)
            self.globalClickMonitor = nil
        }
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
            self.localKeyMonitor = nil
        }
    }

    func closePopover() {
        if popover.isShown {
            popover.performClose(nil)
        }
        stopPopoverDismissMonitors()
    }

    // MARK: - NSPopoverDelegate

    nonisolated func popoverDidShow(_ notification: Notification) {
        Task { @MainActor [weak self] in
            self?.startPopoverDismissMonitors()
        }
    }

    nonisolated func popoverDidClose(_ notification: Notification) {
        Task { @MainActor [weak self] in
            self?.stopPopoverDismissMonitors()
        }
    }

    func applyDockPolicy() {
        let desired: NSApplication.ActivationPolicy = store.preferences.showInDock ? .regular : .accessory
        if NSApp.activationPolicy() != desired {
            NSApp.setActivationPolicy(desired)
        }
    }

    private func makeStatusBarIcon(filled: Bool) -> NSImage {
        let canvasSize = NSSize(width: 18, height: 18)
        let image = NSImage(size: canvasSize, flipped: false) { rect in
            guard let cg = NSGraphicsContext.current?.cgContext else { return false }
            cg.setShouldAntialias(true)
            cg.setAllowsAntialiasing(true)

            // Centered 13.5pt circle inside an 18pt canvas leaves generous margin so
            // macOS Menu Bar never clips the top or bottom edge.
            let circleDiameter: CGFloat = 13.5
            let circleOrigin = (rect.width - circleDiameter) / 2.0
            let circleRect = CGRect(x: circleOrigin, y: circleOrigin, width: circleDiameter, height: circleDiameter)

            let checkPath = NSBezierPath()
            checkPath.lineWidth = 1.55
            checkPath.lineCapStyle = .round
            checkPath.lineJoinStyle = .round
            checkPath.move(to: CGPoint(x: rect.midX - 3.1, y: rect.midY - 0.1))
            checkPath.line(to: CGPoint(x: rect.midX - 0.8, y: rect.midY - 2.4))
            checkPath.line(to: CGPoint(x: rect.midX + 3.3, y: rect.midY + 2.3))

            if filled {
                NSColor.black.setFill()
                NSBezierPath(ovalIn: circleRect).fill()

                cg.saveGState()
                cg.setBlendMode(.clear)
                NSColor.black.setStroke()
                checkPath.stroke()
                cg.restoreGState()
            } else {
                let ring = NSBezierPath(ovalIn: circleRect)
                ring.lineWidth = 1.45
                NSColor.black.setStroke()
                ring.stroke()
                checkPath.stroke()
            }

            return true
        }
        image.isTemplate = true
        return image
    }

    func updateButtonAppearance() {
        guard let button = statusItem.button else { return }
        let count = store.totalIncompleteCount

        button.image = makeStatusBarIcon(filled: count > 0)
        button.imageScaling = .scaleNone
        button.imagePosition = .imageLeading

        if store.preferences.showBadgeCountInMenuBar && count > 0 {
            button.title = " \(count)"
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        } else {
            button.title = ""
        }
        button.toolTip = count == 0 ? "TodoNotch — Semua tugas selesai" : "TodoNotch — \(count) tugas tersisa"
    }

    func openPrimaryInterface() {
        if store.preferences.isNotchEnabled {
            closePopover()
            notchController.expand(interactive: true)
        } else {
            if !popover.isShown {
                togglePopover()
            }
        }
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePrimaryInterface()
            return
        }

        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            closePopover()
            showContextMenu()
        } else {
            togglePrimaryInterface()
        }
    }

    private func togglePrimaryInterface() {
        if store.preferences.isNotchEnabled {
            closePopover()
            notchController.toggle()
        } else {
            togglePopover()
        }
    }

    private func togglePopover(openSettings: Bool = false) {
        guard let button = statusItem.button else { return }
        if popover.isShown && !openSettings {
            closePopover()
        } else {
            if openSettings {
                popoverOpenSettingsToken += 1
                refreshPopoverContent(openSettings: true)
            }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
            popover.contentViewController?.view.window?.makeKey()
            startPopoverDismissMonitors()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        if store.preferences.isNotchEnabled {
            let toggleTitle = notchController.isExpanded ? "Tutup Notch Tasks" : "Buka Notch Tasks"
            let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(menuToggleNotch), keyEquivalent: "")
            toggleItem.target = self
            menu.addItem(toggleItem)
        } else {
            let popTitle = popover.isShown ? "Tutup TodoNotch" : "Buka TodoNotch"
            let popItem = NSMenuItem(title: popTitle, action: #selector(menuOpenPopover), keyEquivalent: "")
            popItem.target = self
            menu.addItem(popItem)
        }

        let quickAddItem = NSMenuItem(title: "Tambah Tugas Cepat", action: #selector(menuQuickAdd), keyEquivalent: "n")
        quickAddItem.target = self
        menu.addItem(quickAddItem)

        let settingsItem = NSMenuItem(title: "Pengaturan...", action: #selector(menuOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let modeNotchItem = NSMenuItem(title: "Mode: Notch + Menu Bar", action: #selector(menuSelectNotchMode), keyEquivalent: "")
        modeNotchItem.target = self
        modeNotchItem.state = store.preferences.displayMode == .notchAndMenuBar ? .on : .off
        menu.addItem(modeNotchItem)

        let modeMenuBarItem = NSMenuItem(title: "Mode: Menu Bar / Taskbar Saja", action: #selector(menuSelectMenuBarOnlyMode), keyEquivalent: "")
        modeMenuBarItem.target = self
        modeMenuBarItem.state = store.preferences.displayMode == .menuBarOnly ? .on : .off
        menu.addItem(modeMenuBarItem)

        let themeSubmenu = NSMenu()
        for theme in AppTheme.allCases {
            let item = NSMenuItem(title: theme.title, action: #selector(menuSelectTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = theme.rawValue
            item.state = store.preferences.theme == theme ? .on : .off
            themeSubmenu.addItem(item)
        }
        let themeRoot = NSMenuItem(title: "Tema", action: nil, keyEquivalent: "")
        themeRoot.submenu = themeSubmenu
        menu.addItem(themeRoot)

        menu.addItem(.separator())

        let wipeDataItem = NSMenuItem(title: "Hapus Semua Data Lokal...", action: #selector(menuWipeData), keyEquivalent: "")
        wipeDataItem.target = self
        menu.addItem(wipeDataItem)

        let uninstallItem = NSMenuItem(title: "Uninstall TodoNotch...", action: #selector(menuUninstall), keyEquivalent: "")
        uninstallItem.target = self
        menu.addItem(uninstallItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Keluar TodoNotch", action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuToggleNotch() {
        notchController.toggle()
    }

    @objc private func menuQuickAdd() {
        if store.preferences.isNotchEnabled {
            notchController.expand(interactive: true, focusQuickAdd: true)
        } else {
            togglePopover()
        }
    }

    @objc private func menuOpenPopover() {
        if notchController.isExpanded { notchController.collapse(force: true) }
        togglePopover()
    }

    @objc private func menuOpenSettings() {
        if store.preferences.isNotchEnabled {
            notchController.expand(interactive: true, openSettings: true)
        } else {
            togglePopover(openSettings: true)
        }
    }

    @objc private func menuSelectNotchMode() {
        store.setDisplayMode(.notchAndMenuBar)
        notchController.applyVisibilityPreference()
    }

    @objc private func menuSelectMenuBarOnlyMode() {
        store.setDisplayMode(.menuBarOnly)
        notchController.applyVisibilityPreference()
    }

    @objc private func menuSelectTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let theme = AppTheme(rawValue: raw) else { return }
        store.setTheme(theme)
    }

    @objc private func menuWipeData() {
        AppUninstaller.confirmAndWipeDataOnly(store: store)
    }

    @objc private func menuUninstall() {
        AppUninstaller.confirmAndUninstallApp(store: store)
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }
}
