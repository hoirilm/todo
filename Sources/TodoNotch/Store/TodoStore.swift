import AppKit
import Foundation
import SwiftUI

@MainActor
@Observable
final class TodoStore {
    var lists: [TaskList] = []
    var tasks: [TodoItem] = []
    var selectedTab: ListSelection = .starred
    var preferences: AppPreferences = AppPreferences()

    /// Tracks the real macOS system appearance (Dark vs Light) so `.system` theme always resolves accurately
    var systemIsDark: Bool = true

    /// UI state shared between Notch & Popover
    var expandedTaskId: UUID? = nil
    var showCompletedSection: Bool = false

    /// Set to true during uninstall so applicationWillTerminate won't re-create tasks.json
    var suppressPersistence: Bool = false

    private let storageURL: URL
    private var themeChangeObserver: NSObjectProtocol?

    var resolvedColorScheme: ColorScheme {
        switch preferences.theme {
        case .dark: return .dark
        case .light: return .light
        case .system: return systemIsDark ? .dark : .light
        }
    }

    var storageDirectoryURL: URL {
        storageURL.deletingLastPathComponent()
    }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("TodoNotch", isDirectory: true)
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        self.storageURL = appDir.appendingPathComponent("tasks.json")
        load()
        refreshSystemAppearance()
        observeSystemAppearanceChanges()
    }

    func refreshSystemAppearance() {
        // 1. Instant synchronous read from macOS global domain (immune to NSApp.appearance overrides)
        let globalStyle = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["AppleInterfaceStyle"] as? String
        if let globalStyle {
            systemIsDark = (globalStyle.lowercased() == "dark")
        } else if preferences.theme == .system {
            let match = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
            systemIsDark = (match == .darkAqua)
        } else {
            systemIsDark = false
        }

        // 2. Confirm asynchronously via AppKit effectiveAppearance after NSApp.appearance = nil settles
        if preferences.theme == .system {
            NSApp.appearance = nil
            Task { @MainActor [weak self] in
                await Task.yield()
                guard let self, self.preferences.theme == .system else { return }
                let match = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
                self.systemIsDark = (match == .darkAqua)
            }
        }
    }

    private func observeSystemAppearanceChanges() {
        themeChangeObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(60))
                self?.refreshSystemAppearance()
            }
        }
    }

    // MARK: - Computed Queries

    var totalIncompleteCount: Int {
        tasks.filter { !$0.isCompleted }.count
    }

    var starredIncompleteCount: Int {
        tasks.filter { !$0.isCompleted && $0.isStarred }.count
    }

    var nextDueTask: TodoItem? {
        let incomplete = tasks.filter { !$0.isCompleted }
        let withDue = incomplete.filter { $0.dueDate != nil }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        if let firstDue = withDue.first {
            return firstDue
        }
        return incomplete.first(where: { $0.isStarred }) ?? incomplete.first
    }

    var currentListIdForNewTask: UUID {
        switch selectedTab {
        case .list(let id):
            if lists.contains(where: { $0.id == id }) {
                return id
            }
            return lists.first?.id ?? ensureDefaultList().id
        case .starred:
            return lists.first?.id ?? ensureDefaultList().id
        }
    }

    var currentListName: String {
        switch selectedTab {
        case .starred:
            return "Starred"
        case .list(let id):
            return lists.first(where: { $0.id == id })?.name ?? "My Tasks"
        }
    }

    var activeTasks: [TodoItem] {
        let filtered: [TodoItem]
        switch selectedTab {
        case .starred:
            filtered = tasks.filter { !$0.isCompleted && $0.isStarred }
        case .list(let listId):
            filtered = tasks.filter { !$0.isCompleted && $0.listId == listId }
        }
        return sortTasks(filtered)
    }

    var completedTasks: [TodoItem] {
        let filtered: [TodoItem]
        switch selectedTab {
        case .starred:
            filtered = tasks.filter { $0.isCompleted && $0.isStarred }
        case .list(let listId):
            filtered = tasks.filter { $0.isCompleted && $0.listId == listId }
        }
        return filtered.sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
    }

    func incompleteCount(for listId: UUID) -> Int {
        tasks.filter { $0.listId == listId && !$0.isCompleted }.count
    }

    func listName(for listId: UUID) -> String {
        lists.first(where: { $0.id == listId })?.name ?? "My Tasks"
    }

    private func sortTasks(_ items: [TodoItem]) -> [TodoItem] {
        switch preferences.sortOption {
        case .myOrder:
            return items.sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.createdAt > $1.createdAt
            }
        case .dueDate:
            return items.sorted {
                switch ($0.dueDate, $1.dueDate) {
                case let (d1?, d2?):
                    if d1 != d2 { return d1 < d2 }
                    return $0.createdAt > $1.createdAt
                case (_?, nil):
                    return true
                case (nil, _?):
                    return false
                case (nil, nil):
                    return $0.createdAt > $1.createdAt
                }
            }
        case .starredRecently:
            return items.sorted {
                if $0.isStarred != $1.isStarred { return $0.isStarred && !$1.isStarred }
                return $0.createdAt > $1.createdAt
            }
        }
    }

    // MARK: - List CRUD

    @discardableResult
    private func ensureDefaultList() -> TaskList {
        if let first = lists.first { return first }
        let defaultList = TaskList(name: "My Tasks", colorHex: "#4285F4")
        lists.append(defaultList)
        selectedTab = .list(defaultList.id)
        save()
        return defaultList
    }

    @discardableResult
    func addList(name: String, colorHex: String = "#4285F4") -> TaskList? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let newList = TaskList(name: trimmed, colorHex: colorHex)
        lists.append(newList)
        selectedTab = .list(newList.id)
        save()
        return newList
    }

    func renameList(id: UUID, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = lists.firstIndex(where: { $0.id == id }) else { return }
        lists[idx].name = trimmed
        save()
    }

    func deleteList(id: UUID) {
        guard lists.count > 1 else { return } // Keep at least one list like Google Tasks
        lists.removeAll { $0.id == id }
        tasks.removeAll { $0.listId == id }
        if selectedTab == .list(id), let first = lists.first {
            selectedTab = .list(first.id)
        }
        save()
    }

    // MARK: - Task CRUD

    func addTask(
        title: String,
        notes: String = "",
        dueDate: Date? = nil,
        isStarred: Bool? = nil,
        listId: UUID? = nil
    ) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let targetListId = listId ?? currentListIdForNewTask
        let starred = isStarred ?? (selectedTab == .starred)
        let minOrder = (tasks.map(\.sortOrder).min() ?? 0) - 1

        let item = TodoItem(
            listId: targetListId,
            title: trimmed,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            isStarred: starred,
            dueDate: dueDate,
            sortOrder: minOrder
        )
        tasks.insert(item, at: 0)
        save()
    }

    func toggleTaskCompletion(_ taskId: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        if tasks[idx].isCompleted && expandedTaskId == taskId {
            expandedTaskId = nil
        }
        save()
    }

    func toggleTaskStar(_ taskId: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].isStarred.toggle()
        save()
    }

    func updateTask(
        _ taskId: UUID,
        title: String? = nil,
        notes: String? = nil,
        dueDate: Date?? = nil,
        listId: UUID? = nil
    ) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        if let title {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { tasks[idx].title = trimmed }
        }
        if let notes {
            tasks[idx].notes = notes
        }
        if let dueDate {
            tasks[idx].dueDate = dueDate
        }
        if let listId {
            tasks[idx].listId = listId
        }
        save()
    }

    func deleteTask(_ taskId: UUID) {
        tasks.removeAll { $0.id == taskId }
        if expandedTaskId == taskId {
            expandedTaskId = nil
        }
        save()
    }

    func clearCompletedInCurrentView() {
        switch selectedTab {
        case .starred:
            tasks.removeAll { $0.isCompleted && $0.isStarred }
        case .list(let listId):
            tasks.removeAll { $0.isCompleted && $0.listId == listId }
        }
        save()
    }

    // MARK: - Subtask CRUD

    func addSubtask(to taskId: UUID, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].subtasks.append(SubTask(title: trimmed))
        save()
    }

    func toggleSubtask(taskId: UUID, subtaskId: UUID) {
        guard let tIdx = tasks.firstIndex(where: { $0.id == taskId }),
              let sIdx = tasks[tIdx].subtasks.firstIndex(where: { $0.id == subtaskId }) else { return }
        tasks[tIdx].subtasks[sIdx].isCompleted.toggle()
        save()
    }

    func deleteSubtask(taskId: UUID, subtaskId: UUID) {
        guard let tIdx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[tIdx].subtasks.removeAll { $0.id == subtaskId }
        save()
    }

    // MARK: - Preferences

    func setSortOption(_ option: TaskSortOption) {
        preferences.sortOption = option
        save()
    }

    func setDisplayMode(_ mode: DisplayMode) {
        preferences.displayMode = mode
        preferences.showNotchPill = (mode == .notchAndMenuBar)
        save()
    }

    func setShowNotchPill(_ show: Bool) {
        preferences.showNotchPill = show
        preferences.displayMode = show ? .notchAndMenuBar : .menuBarOnly
        save()
    }

    func updatePreferences(_ update: (inout AppPreferences) -> Void) {
        update(&preferences)
        save()
    }

    func setTheme(_ theme: AppTheme) {
        preferences.theme = theme
        NSApp.appearance = theme.nsAppearance
        if theme == .system {
            refreshSystemAppearance()
        }
        save()
    }

    func resetToEmptyState() {
        let defaultList = TaskList(name: "My Tasks", colorHex: "#4285F4")
        lists = [defaultList]
        tasks = []
        selectedTab = .list(defaultList.id)
        expandedTaskId = nil
        showCompletedSection = false
        preferences = AppPreferences()
    }

    // MARK: - Persistence

    func save() {
        guard !suppressPersistence else { return }
        let dir = storageURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let state = PersistedState(
            lists: lists,
            tasks: tasks,
            selectedTab: selectedTab,
            preferences: preferences
        )
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(state)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            NSLog("TodoNotch: failed to save state: \(error.localizedDescription)")
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            seedInitialData()
            return
        }
        do {
            let data = try Data(contentsOf: storageURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let state = try decoder.decode(PersistedState.self, from: data)
            self.lists = state.lists
            self.tasks = state.tasks
            self.selectedTab = state.selectedTab
            self.preferences = state.preferences
            if self.lists.isEmpty {
                _ = ensureDefaultList()
            }
        } catch {
            NSLog("TodoNotch: failed to load state, seeding default: \(error.localizedDescription)")
            seedInitialData()
        }
    }

    private func seedInitialData() {
        let myTasks = TaskList(name: "My Tasks", colorHex: "#4285F4")
        let work = TaskList(name: "Work", colorHex: "#34A853")
        let personal = TaskList(name: "Personal", colorHex: "#FBBC04")
        self.lists = [myTasks, work, personal]
        self.selectedTab = .list(myTasks.id)

        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)

        self.tasks = [
            TodoItem(
                listId: myTasks.id,
                title: "Welcome to TodoNotch",
                notes: "Hover or click the top notch pill anytime to check your tasks.",
                isStarred: true,
                dueDate: today,
                subtasks: [
                    SubTask(title: "Click a task to add notes, due date, or subtasks"),
                    SubTask(title: "Try switching lists or pinning the notch open")
                ],
                sortOrder: 0
            ),
            TodoItem(
                listId: myTasks.id,
                title: "Review weekly priorities",
                notes: "",
                isStarred: false,
                dueDate: tomorrow,
                sortOrder: 1
            )
        ]
        save()
    }
}
