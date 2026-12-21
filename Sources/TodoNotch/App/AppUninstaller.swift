import AppKit
import Foundation

@MainActor
enum AppUninstaller {
    static let bundleIdentifier = Bundle.main.bundleIdentifier ?? "com.local.todonotch"

    /// All local data paths created by or associated with TodoNotch.
    static func localDataPaths(storageDirectory: URL) -> [URL] {
        let fm = FileManager.default
        let library = fm.urls(for: .libraryDirectory, in: .userDomainMask).first!
        var urls: [URL] = [
            storageDirectory,
            library.appendingPathComponent("Caches/\(bundleIdentifier)", isDirectory: true),
            library.appendingPathComponent("Preferences/\(bundleIdentifier).plist", isDirectory: false),
            library.appendingPathComponent("Saved Application State/\(bundleIdentifier).savedState", isDirectory: true),
            library.appendingPathComponent("HTTPStorages/\(bundleIdentifier)", isDirectory: true),
        ]
        // Deduplicate paths
        var seen = Set<String>()
        urls = urls.filter { seen.insert($0.standardizedFileURL.path).inserted }
        return urls
    }

    /// Removes all local tasks, preferences, caches, and UserDefaults without removing the app bundle.
    static func wipeLocalDataOnly(store: TodoStore) {
        let fm = FileManager.default
        for url in localDataPaths(storageDirectory: store.storageDirectoryURL) {
            try? fm.removeItem(at: url)
        }
        UserDefaults.standard.removePersistentDomain(forName: bundleIdentifier)
        UserDefaults.standard.synchronize()
        store.resetToEmptyState()
    }

    /// Presents a native confirmation dialog to wipe all local data only.
    static func confirmAndWipeDataOnly(store: TodoStore) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Hapus Semua Data Lokal?"
        alert.informativeText = """
        Semua daftar tugas, subtask, dan pengaturan TodoNotch yang tersimpan di Mac ini akan dihapus permanen. Aplikasi tetap terpasang.
        """
        alert.addButton(withTitle: "Hapus Semua Data")
        alert.addButton(withTitle: "Batal")
        alert.buttons.first?.hasDestructiveAction = true

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        guard response == .alertFirstButtonReturn else { return }

        wipeLocalDataOnly(store: store)
    }

    /// Presents a native confirmation dialog and performs a full uninstall:
    /// wipes all local data/caches/preferences AND removes TodoNotch.app, then quits.
    static func confirmAndUninstallApp(store: TodoStore) {
        let runningAppURL = Bundle.main.bundleURL
        let isRunningFromAppBundle = runningAppURL.pathExtension.lowercased() == "app"
        let applicationsAppURL = URL(fileURLWithPath: "/Applications/TodoNotch.app")

        var bundleTargets: [URL] = []
        if isRunningFromAppBundle {
            bundleTargets.append(runningAppURL)
        }
        if FileManager.default.fileExists(atPath: applicationsAppURL.path),
           !bundleTargets.contains(where: { $0.standardizedFileURL.path == applicationsAppURL.standardizedFileURL.path }) {
            bundleTargets.append(applicationsAppURL)
        }

        let appSummary: String
        if bundleTargets.isEmpty {
            appSummary = "• Semua data lokal & pengaturan di Library"
        } else {
            let pathsText = bundleTargets.map { "• \($0.path)" }.joined(separator: "\n")
            appSummary = """
            • Semua tugas, pengaturan, dan cache lokal di Library
            \(pathsText)
            """
        }

        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "Uninstall TodoNotch?"
        alert.informativeText = """
        Tindakan ini tidak dapat dibatalkan dan akan menghapus:

        \(appSummary)

        Aplikasi akan langsung ditutup setelah penghapusan.
        """
        alert.addButton(withTitle: "Uninstall & Hapus Semua")
        alert.addButton(withTitle: "Batal")
        alert.buttons.first?.hasDestructiveAction = true

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        guard response == .alertFirstButtonReturn else { return }

        performUninstall(store: store, bundleTargets: bundleTargets)
    }

    private static func performUninstall(store: TodoStore, bundleTargets: [URL]) {
        // Prevent AppDelegate.applicationWillTerminate from re-writing tasks.json
        store.suppressPersistence = true

        let fm = FileManager.default
        for url in localDataPaths(storageDirectory: store.storageDirectoryURL) {
            try? fm.removeItem(at: url)
        }
        UserDefaults.standard.removePersistentDomain(forName: bundleIdentifier)
        UserDefaults.standard.synchronize()

        // Remove installed .app bundles right after this process terminates
        if !bundleTargets.isEmpty {
            let pid = ProcessInfo.processInfo.processIdentifier
            let quotedPaths = bundleTargets
                .map { "'" + $0.path.replacingOccurrences(of: "'", with: "'\\''") + "'" }
                .joined(separator: " ")

            let script = """
            while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
            rm -rf \(quotedPaths)
            """

            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", script]
            try? process.run()
        }

        NSApp.terminate(nil)
    }
}
