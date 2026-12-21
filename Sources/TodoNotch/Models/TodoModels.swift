import Foundation

struct TaskList: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    var colorHex: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, colorHex: String = "#4285F4", createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.createdAt = createdAt
    }
}

struct SubTask: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var isCompleted: Bool

    init(id: UUID = UUID(), title: String, isCompleted: Bool = false) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
    }
}

struct TodoItem: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var listId: UUID
    var title: String
    var notes: String
    var isCompleted: Bool
    var completedAt: Date?
    var isStarred: Bool
    var dueDate: Date?
    var subtasks: [SubTask]
    var createdAt: Date
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        listId: UUID,
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        isStarred: Bool = false,
        dueDate: Date? = nil,
        subtasks: [SubTask] = [],
        createdAt: Date = Date(),
        sortOrder: Int = 0
    ) {
        self.id = id
        self.listId = listId
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.isStarred = isStarred
        self.dueDate = dueDate
        self.subtasks = subtasks
        self.createdAt = createdAt
        self.sortOrder = sortOrder
    }

    var isOverdue: Bool {
        guard let dueDate, !isCompleted else { return false }
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return dueDate < startOfToday
    }

    var isDueToday: Bool {
        guard let dueDate else { return false }
        return Calendar.current.isDateInToday(dueDate)
    }

    var isDueTomorrow: Bool {
        guard let dueDate else { return false }
        return Calendar.current.isDateInTomorrow(dueDate)
    }
}

enum ListSelection: Codable, Equatable, Hashable {
    case starred
    case list(UUID)
}

enum TaskSortOption: String, Codable, CaseIterable, Identifiable {
    case myOrder = "My order"
    case dueDate = "Date"
    case starredRecently = "Starred first"

    var id: String { rawValue }
}

enum DisplayMode: String, Codable, CaseIterable, Identifiable {
    case notchAndMenuBar = "notchAndMenuBar"
    case menuBarOnly = "menuBarOnly"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notchAndMenuBar: return "Notch + Menu Bar"
        case .menuBarOnly: return "Menu Bar Saja"
        }
    }

    var subtitle: String {
        switch self {
        case .notchAndMenuBar: return "Tampilkan pil interaktif di notch atas layar dan ikon di menu bar"
        case .menuBarOnly: return "Sembunyikan notch, akses hanya lewat ikon di bar atas Mac"
        }
    }
}

enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case dark = "dark"
    case light = "light"
    case system = "system"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: return "Gelap"
        case .light: return "Terang"
        case .system: return "Sistem"
        }
    }

    var iconName: String {
        switch self {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }
}

struct AppPreferences: Codable, Equatable {
    var displayMode: DisplayMode = .notchAndMenuBar
    var theme: AppTheme = .dark
    var hoverToOpen: Bool = true
    var showNotchPill: Bool = true
    var showBadgeCountInMenuBar: Bool = true
    var showInDock: Bool = false
    var sortOption: TaskSortOption = .myOrder

    enum CodingKeys: String, CodingKey {
        case displayMode
        case theme
        case hoverToOpen
        case showNotchPill
        case showBadgeCountInMenuBar
        case showInDock
        case sortOption
    }

    init(
        displayMode: DisplayMode = .notchAndMenuBar,
        theme: AppTheme = .dark,
        hoverToOpen: Bool = true,
        showNotchPill: Bool = true,
        showBadgeCountInMenuBar: Bool = true,
        showInDock: Bool = false,
        sortOption: TaskSortOption = .myOrder
    ) {
        self.displayMode = displayMode
        self.theme = theme
        self.hoverToOpen = hoverToOpen
        self.showNotchPill = showNotchPill
        self.showBadgeCountInMenuBar = showBadgeCountInMenuBar
        self.showInDock = showInDock
        self.sortOption = sortOption
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let savedShowNotch = try c.decodeIfPresent(Bool.self, forKey: .showNotchPill) ?? true
        self.showNotchPill = savedShowNotch
        self.displayMode = try c.decodeIfPresent(DisplayMode.self, forKey: .displayMode)
            ?? (savedShowNotch ? .notchAndMenuBar : .menuBarOnly)
        self.theme = try c.decodeIfPresent(AppTheme.self, forKey: .theme) ?? .dark
        self.hoverToOpen = try c.decodeIfPresent(Bool.self, forKey: .hoverToOpen) ?? true
        self.showBadgeCountInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showBadgeCountInMenuBar) ?? true
        self.showInDock = try c.decodeIfPresent(Bool.self, forKey: .showInDock) ?? false
        self.sortOption = try c.decodeIfPresent(TaskSortOption.self, forKey: .sortOption) ?? .myOrder
    }

    var isNotchEnabled: Bool {
        displayMode == .notchAndMenuBar && showNotchPill
    }
}

struct PersistedState: Codable {
    var lists: [TaskList]
    var tasks: [TodoItem]
    var selectedTab: ListSelection
    var preferences: AppPreferences
}
