import SwiftUI

/// Tactile Google Tasks-style circular checkbox with full hit-testable area
/// (never relies on Color.clear hit-testing) and spring bounce feedback.
struct CheckCircleButton: View {
    let isCompleted: Bool
    var diameter: CGFloat = 18
    var hitSize: CGFloat = 24
    let action: () -> Void

    @State private var isHovering = false
    @State private var bounce = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.62)) {
                bounce = true
            }
            action()
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(180))
                withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                    bounce = false
                }
            }
        } label: {
            ZStack {
                // Invisible solid hit target covering the full button frame
                Rectangle()
                    .fill(Color.white.opacity(0.001))

                Circle()
                    .fill(
                        isCompleted
                            ? Color.googleBlue
                            : (isHovering ? Color.googleBlue.opacity(0.18) : Color.white.opacity(0.001))
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(
                                isCompleted
                                    ? Color.googleBlue
                                    : (isHovering ? Color.googleBlueLight : Color.white.opacity(0.45)),
                                lineWidth: diameter >= 17 ? 1.7 : 1.4
                            )
                    )
                    .frame(width: diameter, height: diameter)
                    .scaleEffect(bounce ? 1.18 : (isHovering ? 1.06 : 1.0))

                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: diameter * 0.54, weight: .bold))
                        .foregroundStyle(.white)
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                } else if isHovering {
                    Image(systemName: "checkmark")
                        .font(.system(size: diameter * 0.50, weight: .bold))
                        .foregroundStyle(Color.googleBlueLight.opacity(0.75))
                        .transition(.opacity)
                }
            }
            .frame(width: hitSize, height: hitSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                isHovering = hovering
            }
        }
    }
}

struct TaskRowView: View {
    @Bindable var store: TodoStore
    let task: TodoItem
    var showListBadge: Bool = false

    @State private var isHovered = false
    @State private var draftTitle = ""
    @State private var draftNotes = ""
    @State private var newSubtaskTitle = ""
    @State private var showDatePicker = false

    private var isExpanded: Bool {
        store.expandedTaskId == task.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            mainRow

            if isExpanded && !task.isCompleted {
                expandedEditor
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    isExpanded
                        ? Color.notchCard
                        : (isHovered ? Color.white.opacity(0.06) : Color.clear)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isExpanded ? Color.white.opacity(0.10) : Color.clear, lineWidth: 1)
        )
        .animation(.spring(response: 0.34, dampingFraction: 0.84), value: isExpanded)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onChange(of: isExpanded) { _, nowExpanded in
            if nowExpanded {
                draftTitle = task.title
                draftNotes = task.notes
            }
        }
        .onAppear {
            draftTitle = task.title
            draftNotes = task.notes
        }
    }

    // MARK: - Main Row

    private var mainRow: some View {
        HStack(alignment: .top, spacing: 8) {
            CheckCircleButton(isCompleted: task.isCompleted, diameter: 18, hitSize: 24) {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                    store.toggleTaskCompletion(task.id)
                }
            }
            .padding(.top, -1)

            // Title & metadata
            VStack(alignment: .leading, spacing: 4) {
                if isExpanded && !task.isCompleted {
                    TextField("Task title", text: $draftTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .onChange(of: draftTitle) { _, newValue in
                            store.updateTask(task.id, title: newValue)
                        }
                } else {
                    Text(task.title)
                        .font(.system(size: 13, weight: .regular))
                        .strikethrough(task.isCompleted, color: .white.opacity(0.4))
                        .foregroundStyle(task.isCompleted ? .white.opacity(0.42) : .white.opacity(0.95))
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !isExpanded {
                    if !task.notes.isEmpty {
                        Text(task.notes)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(2)
                    }

                    metadataBadges
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
            .contentShape(Rectangle())
            .onTapGesture {
                guard !task.isCompleted else { return }
                withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                    store.expandedTaskId = isExpanded ? nil : task.id
                }
            }

            // Right side: Star or Delete when completed
            HStack(spacing: 6) {
                if task.isCompleted {
                    if isHovered {
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                store.deleteTask(task.id)
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.white.opacity(0.5))
                                .frame(width: 24, height: 24)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("Hapus tugas")
                    }
                } else {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.68)) {
                            store.toggleTaskStar(task.id)
                        }
                    } label: {
                        Image(systemName: task.isStarred ? "star.fill" : "star")
                            .font(.system(size: 13))
                            .foregroundStyle(
                                task.isStarred
                                    ? Color.googleStar
                                    : .white.opacity(isHovered || isExpanded ? 0.48 : 0.16)
                            )
                            .scaleEffect(task.isStarred ? 1.06 : 1.0)
                            .frame(width: 24, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(task.isStarred ? "Hapus bintang" : "Tandai bintang")
                }
            }
            .padding(.top, -1)
        }
    }

    @ViewBuilder
    private var metadataBadges: some View {
        let hasDue = task.dueDate != nil
        let hasSubtasks = !task.subtasks.isEmpty

        if hasDue || hasSubtasks || showListBadge {
            HStack(spacing: 6) {
                if let due = task.dueDate {
                    HStack(spacing: 3.5) {
                        Image(systemName: "calendar")
                            .font(.system(size: 9.5))
                        Text(TaskDateFormatter.label(for: due))
                            .font(.system(size: 10.5, weight: .medium))
                    }
                    .foregroundStyle(dueDateForegroundColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(dueDateBackgroundColor, in: Capsule())
                }

                if hasSubtasks {
                    let doneCount = task.subtasks.filter(\.isCompleted).count
                    HStack(spacing: 3) {
                        Image(systemName: "checklist")
                            .font(.system(size: 9.5))
                        Text("\(doneCount)/\(task.subtasks.count)")
                            .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2.5)
                    .background(Color.white.opacity(0.06), in: Capsule())
                }

                if showListBadge {
                    Text(store.listName(for: task.listId))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2.5)
                        .background(Color.white.opacity(0.06), in: Capsule())
                }
            }
            .padding(.top, 2)
        }
    }

    private var dueDateForegroundColor: Color {
        if task.isOverdue { return Color.googleRed }
        if task.isDueToday { return Color.googleBlueLight }
        return .white.opacity(0.68)
    }

    private var dueDateBackgroundColor: Color {
        if task.isOverdue { return Color.googleRed.opacity(0.16) }
        if task.isDueToday { return Color.googleBlue.opacity(0.20) }
        return Color.white.opacity(0.07)
    }

    // MARK: - Inline Expanded Editor

    private var expandedEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Details / Notes
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "text.alignleft")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.top, 2)

                TextField("Tambah detail", text: $draftNotes, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.84))
                    .lineLimit(1...4)
                    .onChange(of: draftNotes) { _, newValue in
                        store.updateTask(task.id, notes: newValue)
                    }
            }
            .padding(.leading, 32)
            .padding(.top, 6)

            // Due Date Controls
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.4))

                datePresetButton("Today", daysFromToday: 0)
                datePresetButton("Tomorrow", daysFromToday: 1)
                datePresetButton("Next Week", daysFromToday: 7)

                Button {
                    showDatePicker.toggle()
                } label: {
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 11.5))
                        .foregroundStyle(task.dueDate != nil ? Color.googleBlueLight : .white.opacity(0.6))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3.5)
                        .background(Color.white.opacity(0.07), in: Capsule())
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showDatePicker, arrowEdge: .bottom) {
                    DatePicker(
                        "Due date",
                        selection: Binding(
                            get: { task.dueDate ?? Date() },
                            set: { store.updateTask(task.id, dueDate: .some(Calendar.current.startOfDay(for: $0))) }
                        ),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .padding(12)
                }

                if task.dueDate != nil {
                    Button {
                        withAnimation(.easeOut(duration: 0.16)) {
                            store.updateTask(task.id, dueDate: .some(nil))
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .help("Hapus tanggal")
                }

                Spacer()
            }
            .padding(.leading, 32)

            // Subtasks section
            VStack(alignment: .leading, spacing: 3) {
                ForEach(task.subtasks) { sub in
                    HStack(spacing: 6) {
                        CheckCircleButton(isCompleted: sub.isCompleted, diameter: 14, hitSize: 22) {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                store.toggleSubtask(taskId: task.id, subtaskId: sub.id)
                            }
                        }

                        Text(sub.title)
                            .font(.system(size: 12))
                            .strikethrough(sub.isCompleted, color: .white.opacity(0.35))
                            .foregroundStyle(sub.isCompleted ? .white.opacity(0.4) : .white.opacity(0.88))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                    store.toggleSubtask(taskId: task.id, subtaskId: sub.id)
                                }
                            }

                        Button {
                            withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                                store.deleteSubtask(taskId: task.id, subtaskId: sub.id)
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.38))
                                .frame(width: 20, height: 20)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Add subtask input
                HStack(spacing: 8) {
                    Image(systemName: "arrow.turn.down.right")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.38))
                        .frame(width: 22)

                    TextField("Tambah subtask", text: $newSubtaskTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.85))
                        .onSubmit {
                            let trimmed = newSubtaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                                store.addSubtask(to: task.id, title: trimmed)
                                newSubtaskTitle = ""
                            }
                        }
                }
                .padding(.top, 2)
            }
            .padding(.leading, 28)

            Divider()
                .overlay(Color.white.opacity(0.07))
                .padding(.leading, 32)

            // Footer actions
            HStack(spacing: 10) {
                Menu {
                    ForEach(store.lists) { list in
                        Button {
                            store.updateTask(task.id, listId: list.id)
                        } label: {
                            HStack {
                                Text(list.name)
                                if list.id == task.listId {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "tray")
                            .font(.system(size: 10.5))
                        Text(store.listName(for: task.listId))
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(.white.opacity(0.62))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        store.deleteTask(task.id)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                            .font(.system(size: 10.5))
                        Text("Hapus")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(Color.googleRed.opacity(0.88))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button("Selesai") {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                        store.expandedTaskId = nil
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.googleBlueLight)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
            }
            .padding(.leading, 32)
        }
    }

    private func datePresetButton(_ label: String, daysFromToday: Int) -> some View {
        let targetDate = Calendar.current.date(
            byAdding: .day,
            value: daysFromToday,
            to: Calendar.current.startOfDay(for: Date())
        )!
        let isSelected: Bool = {
            guard let due = task.dueDate else { return false }
            return Calendar.current.isDate(due, inSameDayAs: targetDate)
        }()

        return Button {
            withAnimation(.easeOut(duration: 0.16)) {
                store.updateTask(task.id, dueDate: .some(isSelected ? nil : targetDate))
            }
        } label: {
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3.5)
                .background(
                    isSelected ? Color.googleBlue.opacity(0.88) : Color.white.opacity(0.07),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }
}
