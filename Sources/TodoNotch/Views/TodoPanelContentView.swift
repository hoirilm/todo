import SwiftUI

struct TodoPanelContentView: View {
    @Bindable var store: TodoStore
    @Binding var isPinned: Bool
    var focusQuickAddToken: Int
    var openSettingsToken: Int = 0
    var showsNotchChrome: Bool
    var onClose: () -> Void

    @Environment(\.colorScheme) private var systemColorScheme
    @Namespace private var tabIndicatorNamespace

    @State private var showingSettings = false
    @State private var isQuickAddExpanded = false
    @State private var newTaskTitle = ""
    @State private var newTaskNotes = ""
    @State private var newTaskDueDate: Date? = nil
    @State private var newTaskStarred = false
    @State private var showNewTaskDatePicker = false

    @State private var isCreatingList = false
    @State private var newListName = ""
    @State private var newListColorHex = "#4285F4"

    @State private var isRenamingList = false
    @State private var renameListText = ""

    @FocusState private var quickAddFocused: Bool
    @FocusState private var newListFocused: Bool

    private let paletteHexes = ["#4285F4", "#34A853", "#FBBC04", "#EA4335", "#A142F4", "#24C1E0"]

    private var effectiveColorScheme: ColorScheme {
        store.preferences.theme.preferredColorScheme ?? systemColorScheme
    }

    private var palette: AppPalette {
        AppPalette(colorScheme: effectiveColorScheme)
    }

    var body: some View {
        ZStack {
            if showingSettings {
                SettingsView(store: store, palette: palette) {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                        showingSettings = false
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            } else {
                tasksMainView
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
            }
        }
        .background(showsNotchChrome ? Color.clear : palette.surface)
        .preferredColorScheme(store.preferences.theme.preferredColorScheme)
        .animation(.spring(response: 0.34, dampingFraction: 0.84), value: showingSettings)
        .animation(.easeInOut(duration: 0.2), value: store.preferences.theme)
        .onChange(of: focusQuickAddToken) { _, _ in
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                showingSettings = false
                isQuickAddExpanded = true
            }
            quickAddFocused = true
        }
        .onChange(of: openSettingsToken) { _, newValue in
            if newValue > 0 {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                    showingSettings = true
                }
            }
        }
        .onAppear {
            if openSettingsToken > 0 {
                showingSettings = true
            }
        }
    }

    private var tasksMainView: some View {
        VStack(spacing: 0) {
            topHeaderBar
            listTabsBar

            if isCreatingList {
                createListInlineBar
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            if isRenamingList {
                renameListInlineBar
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            Divider()
                .overlay(palette.divider)

            quickAddSection
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 8)

            taskScrollArea
        }
    }

    // MARK: - Top Header

    private var topHeaderBar: some View {
        HStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.accent)
                Text("Tasks")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)

                if store.totalIncompleteCount > 0 {
                    Text("\(store.totalIncompleteCount)")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(palette.accent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(palette.accentFill.opacity(0.15), in: Capsule())
                        .contentTransition(.numericText())
                }
            }

            Spacer()

            // Quick dark/light theme toggle right in header
            Button {
                let next: AppTheme = effectiveColorScheme == .dark ? .light : .dark
                withAnimation(.easeInOut(duration: 0.22)) {
                    store.setTheme(next)
                }
            } label: {
                Image(systemName: effectiveColorScheme == .dark ? "sun.max" : "moon.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(effectiveColorScheme == .dark ? "Beralih ke Tema Terang" : "Beralih ke Tema Gelap")

            // Sort & list options menu
            Menu {
                Section("Urutkan") {
                    ForEach(TaskSortOption.allCases) { option in
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                store.setSortOption(option)
                            }
                        } label: {
                            HStack {
                                Text(option.rawValue)
                                if store.preferences.sortOption == option {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }

                if case .list(let listId) = store.selectedTab {
                    Divider()
                    Button("Ubah nama list") {
                        renameListText = store.listName(for: listId)
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                            isCreatingList = false
                            isRenamingList = true
                        }
                    }
                    if !store.completedTasks.isEmpty {
                        Button("Hapus semua yang selesai") {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                store.clearCompletedInCurrentView()
                            }
                        }
                    }
                    if store.lists.count > 1 {
                        Button("Hapus list", role: .destructive) {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                store.deleteList(id: listId)
                            }
                        }
                    }
                } else if !store.completedTasks.isEmpty {
                    Divider()
                    Button("Hapus semua yang selesai") {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            store.clearCompletedInCurrentView()
                        }
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 13.5))
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Opsi list & urutan")

            // Settings button
            Button {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                    showingSettings = true
                }
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Pengaturan")

            if showsNotchChrome {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        isPinned.toggle()
                    }
                } label: {
                    Image(systemName: isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 12))
                        .foregroundStyle(isPinned ? palette.accent : palette.textSecondary)
                        .frame(width: 24, height: 24)
                        .background(
                            Circle().fill(isPinned ? palette.accentFill.opacity(0.18) : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(isPinned ? "Lepas pin notch" : "Pin notch tetap terbuka")

                Button(action: onClose) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Tutup (Esc)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 6)
    }

    // MARK: - Horizontal List Tabs

    private var listTabsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                tabButton(
                    isSelected: store.selectedTab == .starred,
                    accentColor: palette.star
                ) {
                    HStack(spacing: 4) {
                        Image(systemName: store.selectedTab == .starred ? "star.fill" : "star")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.selectedTab == .starred ? palette.star : palette.textSecondary)
                        if store.starredIncompleteCount > 0 {
                            Text("\(store.starredIncompleteCount)")
                                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                                .foregroundStyle(palette.textMuted)
                        }
                    }
                } action: {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.80)) {
                        store.selectedTab = .starred
                        store.expandedTaskId = nil
                        isRenamingList = false
                    }
                }

                ForEach(store.lists) { list in
                    let isSelected = store.selectedTab == .list(list.id)
                    let count = store.incompleteCount(for: list.id)
                    tabButton(
                        isSelected: isSelected,
                        accentColor: Color(hex: list.colorHex)
                    ) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(Color(hex: list.colorHex))
                                .frame(width: 6, height: 6)
                            Text(list.name)
                                .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                                .foregroundStyle(isSelected ? palette.textPrimary : palette.textSecondary)
                                .lineLimit(1)
                            if count > 0 {
                                Text("\(count)")
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundStyle(palette.textMuted)
                            }
                        }
                    } action: {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.80)) {
                            store.selectedTab = .list(list.id)
                            store.expandedTaskId = nil
                            isRenamingList = false
                        }
                    }
                }

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        isRenamingList = false
                        isCreatingList.toggle()
                    }
                    if isCreatingList {
                        newListFocused = true
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                            .font(.system(size: 10.5, weight: .bold))
                        Text("New list")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(palette.subtleFill, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.leading, 4)
            }
            .padding(.horizontal, 12)
        }
        .padding(.bottom, 2)
    }

    private func tabButton<Label: View>(
        isSelected: Bool,
        accentColor: Color,
        @ViewBuilder label: () -> Label,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                label()
                    .padding(.horizontal, 10)
                    .padding(.top, 5)

                ZStack {
                    Capsule()
                        .fill(Color.clear)
                        .frame(height: 2.5)
                    if isSelected {
                        Capsule()
                            .fill(accentColor)
                            .frame(height: 2.5)
                            .matchedGeometryEffect(id: "activeTabIndicator", in: tabIndicatorNamespace)
                    }
                }
                .padding(.horizontal, 6)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Inline Create / Rename List

    private var createListInlineBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                TextField("Nama list baru...", text: $newListName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.textPrimary)
                    .focused($newListFocused)
                    .onSubmit { submitNewList() }

                Button("Batal") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        isCreatingList = false
                    }
                    newListName = ""
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textSecondary)

                Button("Buat") { submitNewList() }
                    .buttonStyle(.plain)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(newListName.trimmingCharacters(in: .whitespaces).isEmpty ? palette.textMuted : palette.accent)
                    .disabled(newListName.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            HStack(spacing: 8) {
                Text("Warna")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textMuted)
                ForEach(paletteHexes, id: \.self) { hex in
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 14, height: 14)
                        .overlay(
                            Circle()
                                .stroke(palette.textPrimary, lineWidth: newListColorHex == hex ? 1.8 : 0)
                                .padding(-2)
                        )
                        .onTapGesture {
                            withAnimation(.easeOut(duration: 0.15)) {
                                newListColorHex = hex
                            }
                        }
                }
                Spacer()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(palette.subtleBanner)
    }

    private var renameListInlineBar: some View {
        HStack(spacing: 8) {
            TextField("Nama list...", text: $renameListText)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .foregroundStyle(palette.textPrimary)
                .onSubmit { submitRenameList() }

            Button("Batal") {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                    isRenamingList = false
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 11.5))
            .foregroundStyle(palette.textSecondary)

            Button("Simpan") { submitRenameList() }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(palette.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(palette.subtleBanner)
    }

    private func submitNewList() {
        if store.addList(name: newListName, colorHex: newListColorHex) != nil {
            newListName = ""
            withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                isCreatingList = false
            }
        }
    }

    private func submitRenameList() {
        if case .list(let id) = store.selectedTab {
            store.renameList(id: id, newName: renameListText)
        }
        withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
            isRenamingList = false
        }
    }

    // MARK: - Quick Add Task

    private var quickAddSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(palette.accent)

                TextField("Tambah tugas...", text: $newTaskTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundStyle(palette.textPrimary)
                    .focused($quickAddFocused)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                            isQuickAddExpanded = true
                        }
                    }
                    .onSubmit { submitNewTask() }

                if !newTaskTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: submitNewTask) {
                        Text("Tambah")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(palette.accentFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
                }
            }

            if isQuickAddExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Detail (opsional)", text: $newTaskNotes)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.leading, 27)
                        .onSubmit { submitNewTask() }

                    HStack(spacing: 6) {
                        quickDateChip("Today", date: Calendar.current.startOfDay(for: Date()))
                        quickDateChip("Tomorrow", date: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date()))!)

                        Button {
                            showNewTaskDatePicker.toggle()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 10.5))
                                if let due = newTaskDueDate,
                                   !Calendar.current.isDateInToday(due),
                                   !Calendar.current.isDateInTomorrow(due) {
                                    Text(TaskDateFormatter.label(for: due))
                                        .font(.system(size: 11, weight: .medium))
                                }
                            }
                            .foregroundStyle(newTaskDueDate != nil ? palette.accent : palette.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(palette.subtleFill, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showNewTaskDatePicker, arrowEdge: .bottom) {
                            VStack(spacing: 8) {
                                DatePicker(
                                    "Due date",
                                    selection: Binding(
                                        get: { newTaskDueDate ?? Date() },
                                        set: { newTaskDueDate = Calendar.current.startOfDay(for: $0) }
                                    ),
                                    displayedComponents: .date
                                )
                                .datePickerStyle(.graphical)
                                .labelsHidden()

                                if newTaskDueDate != nil {
                                    Button("Hapus tanggal", role: .destructive) {
                                        newTaskDueDate = nil
                                        showNewTaskDatePicker = false
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.danger)
                                }
                            }
                            .padding(12)
                        }

                        if newTaskDueDate != nil {
                            Button {
                                newTaskDueDate = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textMuted)
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) {
                                newTaskStarred.toggle()
                            }
                        } label: {
                            Image(systemName: (newTaskStarred || store.selectedTab == .starred) ? "star.fill" : "star")
                                .font(.system(size: 13))
                                .foregroundStyle((newTaskStarred || store.selectedTab == .starred) ? palette.star : palette.textMuted)
                                .frame(width: 24, height: 24)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("Tandai bintang")

                        Button {
                            withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                                isQuickAddExpanded = false
                                newTaskNotes = ""
                                newTaskDueDate = nil
                                newTaskStarred = false
                                quickAddFocused = false
                            }
                        } label: {
                            Image(systemName: "chevron.up")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(palette.textMuted)
                                .frame(width: 22, height: 22)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.leading, 27)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    quickAddFocused ? palette.accentFill.opacity(0.6) : palette.border,
                    lineWidth: 1
                )
        )
        .animation(.spring(response: 0.32, dampingFraction: 0.84), value: isQuickAddExpanded)
    }

    private func quickDateChip(_ title: String, date: Date) -> some View {
        let isSelected: Bool = {
            guard let due = newTaskDueDate else { return false }
            return Calendar.current.isDate(due, inSameDayAs: date)
        }()

        return Button {
            withAnimation(.easeOut(duration: 0.15)) {
                newTaskDueDate = isSelected ? nil : date
            }
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isSelected ? .white : palette.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    isSelected ? palette.accentFill : palette.subtleFill,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    private func submitNewTask() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
            store.addTask(
                title: trimmed,
                notes: newTaskNotes,
                dueDate: newTaskDueDate,
                isStarred: store.selectedTab == .starred ? true : newTaskStarred
            )
            newTaskTitle = ""
            newTaskNotes = ""
            newTaskDueDate = nil
            newTaskStarred = false
        }
    }

    // MARK: - Task List & Completed Section

    private var taskScrollArea: some View {
        ScrollView {
            LazyVStack(spacing: 4) {
                let active = store.activeTasks
                let completed = store.completedTasks

                if active.isEmpty && completed.isEmpty {
                    emptyStateView
                        .padding(.top, 44)
                } else if active.isEmpty {
                    allDoneBanner
                        .padding(.vertical, 20)
                } else {
                    ForEach(active) { task in
                        TaskRowView(
                            store: store,
                            task: task,
                            palette: palette,
                            showListBadge: store.selectedTab == .starred
                        )
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .scale(scale: 0.96).combined(with: .opacity)
                        ))
                    }
                }

                if !completed.isEmpty {
                    completedSectionView(completed)
                        .padding(.top, 10)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 16)
            .animation(.spring(response: 0.34, dampingFraction: 0.84), value: store.activeTasks.map(\.id))
            .animation(.spring(response: 0.34, dampingFraction: 0.84), value: store.completedTasks.map(\.id))
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: store.selectedTab == .starred ? "star.circle" : "checkmark.circle")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(store.selectedTab == .starred ? palette.star.opacity(0.65) : palette.accent.opacity(0.65))
            Text(store.selectedTab == .starred ? "Belum ada tugas berbintang" : "Belum ada tugas")
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
            Text(store.selectedTab == .starred ? "Tandai bintang pada tugas penting agar cepat ditemukan di sini." : "Tambahkan tugas di atas untuk memulai.")
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
    }

    private var allDoneBanner: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 26))
                .foregroundStyle(palette.success)
            Text("Semua tugas selesai!")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
            Text("Kerja bagus!")
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textMuted)
        }
    }

    private func completedSectionView(_ completed: [TodoItem]) -> some View {
        VStack(spacing: 4) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        store.showCompletedSection.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .rotationEffect(.degrees(store.showCompletedSection ? 90 : 0))
                        Text("Selesai (\(completed.count))")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(palette.textSecondary)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                if store.showCompletedSection {
                    Button("Bersihkan") {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            store.clearCompletedInCurrentView()
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(palette.danger)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            if store.showCompletedSection {
                ForEach(completed) { task in
                    TaskRowView(
                        store: store,
                        task: task,
                        palette: palette,
                        showListBadge: store.selectedTab == .starred
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }
}
