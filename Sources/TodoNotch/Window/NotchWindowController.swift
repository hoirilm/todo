import AppKit
import SwiftUI

/// Custom NSHostingView that accepts first mouse click even when the panel is non-key,
/// ensuring checkboxes and buttons respond immediately on the very first click after hover.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}

@MainActor
@Observable
final class NotchController {
    let store: TodoStore

    var metrics: NotchMetrics
    var isExpanded: Bool = false
    var isPinned: Bool = false
    var isHovering: Bool = false
    var focusQuickAddToken: Int = 0
    var openSettingsToken: Int = 0

    private var hasUserClickedInside: Bool = false
    private var panel: NotchPanel?
    private var hoverOpenTask: Task<Void, Never>?
    private var hoverCloseTask: Task<Void, Never>?
    private var shrinkFrameTask: Task<Void, Never>?
    private var globalClickMonitor: Any?
    private var localKeyMonitor: Any?
    private var localMouseMonitor: Any?
    private var resignActiveObserver: NSObjectProtocol?
    private var activeSpaceObserver: NSObjectProtocol?

    init(store: TodoStore) {
        self.store = store
        self.metrics = NotchMetrics.detect()
    }

    func setupPanel() {
        let initialFrame = metrics.panelFrame(expanded: false)
        let panel = NotchPanel(contentRect: initialFrame)

        let rootView = NotchContainerView(store: store, controller: self)
        let hostingView = FirstMouseHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = hostingView

        self.panel = panel
        applyVisibilityPreference()
        installMonitors()
    }

    func applyVisibilityPreference() {
        guard let panel else { return }
        panel.appearance = NSAppearance(named: store.resolvedColorScheme == .dark ? .darkAqua : .aqua)
        if store.preferences.isNotchEnabled {
            panel.orderFrontRegardless()
        } else {
            if isExpanded {
                collapse(force: true)
            } else {
                panel.orderOut(nil)
            }
        }
    }

    func refreshScreenMetrics() {
        let updated = NotchMetrics.detect()
        self.metrics = updated
        panel?.setFrame(updated.panelFrame(expanded: isExpanded), display: true)
    }

    // MARK: - Open / Close

    func expand(interactive: Bool, focusQuickAdd: Bool = false, openSettings: Bool = false) {
        hoverOpenTask?.cancel()
        hoverCloseTask?.cancel()
        shrinkFrameTask?.cancel()

        if interactive {
            hasUserClickedInside = true
        }

        metrics = NotchMetrics.detect()
        if let panel {
            panel.setFrame(metrics.panelFrame(expanded: true), display: false)
            panel.orderFrontRegardless()
            if interactive {
                NSApp.activate(ignoringOtherApps: true)
                panel.makeKeyAndOrderFront(nil)
            }
        }

        withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
            isExpanded = true
        }

        if focusQuickAdd {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(160))
                self.focusQuickAddToken += 1
            }
        }

        if openSettings {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(80))
                self.openSettingsToken += 1
            }
        }
    }

    func collapse(force: Bool = false) {
        if isPinned && !force { return }

        hoverOpenTask?.cancel()
        hoverCloseTask?.cancel()
        shrinkFrameTask?.cancel()
        hasUserClickedInside = false

        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            isExpanded = false
        }

        shrinkFrameTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard let self, !self.isExpanded else { return }
            self.panel?.setFrame(self.metrics.panelFrame(expanded: false), display: false)
            if !self.store.preferences.isNotchEnabled {
                self.panel?.orderOut(nil)
            }
        }
    }

    func toggle(focusQuickAdd: Bool = false) {
        if isExpanded {
            collapse(force: true)
        } else {
            expand(interactive: true, focusQuickAdd: focusQuickAdd)
        }
    }

    func markUserInteracted() {
        hasUserClickedInside = true
        if let panel, !panel.isKeyWindow {
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        }
    }

    // MARK: - Hover Handling

    func handleHoverChanged(_ hovering: Bool) {
        isHovering = hovering

        if hovering {
            hoverCloseTask?.cancel()
            if !isExpanded && store.preferences.hoverToOpen && store.preferences.isNotchEnabled {
                hoverOpenTask?.cancel()
                hoverOpenTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(160))
                    guard let self, self.isHovering, !self.isExpanded else { return }
                    self.expand(interactive: false)
                }
            }
        } else {
            hoverOpenTask?.cancel()
            if isExpanded && !isPinned && !hasUserClickedInside {
                hoverCloseTask?.cancel()
                hoverCloseTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(420))
                    guard let self, !self.isHovering, self.isExpanded, !self.isPinned, !self.hasUserClickedInside else { return }
                    self.collapse()
                }
            }
        }
    }

    // MARK: - Event Monitors

    private func installMonitors() {
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isExpanded, !self.isPinned, NSApp.modalWindow == nil else { return }
                let mouseLoc = NSEvent.mouseLocation
                let clickedOwnWindow = NSApp.windows.contains { window in
                    window.isVisible && window.frame.contains(mouseLoc)
                }
                if !clickedOwnWindow {
                    self.collapse()
                }
            }
        }

        resignActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isExpanded, !self.isPinned, NSApp.modalWindow == nil else { return }
                self.collapse()
            }
        }

        activeSpaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isExpanded, !self.isPinned else { return }
                self.collapse()
            }
        }

        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            let isInPanel = MainActor.assumeIsolated { () -> Bool in
                guard let self, let panel = self.panel else { return false }
                if event.window === panel && self.isExpanded {
                    self.markUserInteracted()
                    return true
                }
                return false
            }
            _ = isInPanel
            return event
        }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            let keyCode = event.keyCode
            let isCmdN = event.modifierFlags.contains(.command)
                && event.charactersIgnoringModifiers?.lowercased() == "n"
            let handled = MainActor.assumeIsolated { () -> Bool in
                guard let self, self.isExpanded else { return false }
                if keyCode == 53 { // Escape
                    self.collapse(force: true)
                    return true
                }
                if isCmdN {
                    self.focusQuickAddToken += 1
                    return true
                }
                return false
            }
            return handled ? nil : event
        }
    }

    func teardown() {
        if let globalClickMonitor {
            NSEvent.removeMonitor(globalClickMonitor)
        }
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
        }
        if let localMouseMonitor {
            NSEvent.removeMonitor(localMouseMonitor)
        }
        if let resignActiveObserver {
            NotificationCenter.default.removeObserver(resignActiveObserver)
        }
        if let activeSpaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activeSpaceObserver)
        }
    }
}

final class NotchPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        self.isFloatingPanel = true
        self.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 3)
        self.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.hidesOnDeactivate = false
        self.isMovable = false
        self.isMovableByWindowBackground = false
        self.acceptsMouseMovedEvents = true
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
