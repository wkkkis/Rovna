import SwiftUI

// Architecture mirrors the reference design: a lists home (smart lists
// card + notebooks card), pushed task screens, a floating capsule tab
// bar, and a bright round FAB for quick add. Dark minimal surfaces by
// default; on iOS 26+ every surface is Liquid Glass.

enum AppTab: Hashable {
    case lists, search, settings
}

enum TaskFilter: Hashable {
    case all
    case completed
    case list(UUID)
}

struct ContentView: View {
    @ObservedObject var model: TasksViewModel

    @State private var tab: AppTab = .lists
    @State private var homePath = NavigationPath()
    @State private var newListPresented = false
    @State private var renameTarget: TaskList?

    var body: some View {
        ZStack(alignment: .bottom) {
            // Single page behind the whole app, drawn under the safe
            // areas. Per-screen backgrounds stopped at the safe-area
            // inset and left an unpainted strip below the tab bar.
            ThemedNotebookPaper(theme: model.theme,
                                lineSpacing: NotebookLayout.lineSpacing)
                .ignoresSafeArea()

            Group {
                switch tab {
                case .lists:
                    NavigationStack(path: $homePath) {
                        HomeListsView(model: model,
                                      newListPresented: $newListPresented,
                                      renameTarget: $renameTarget)
                            .navigationDestination(for: TaskFilter.self) { filter in
                                TaskListScreen(model: model, filter: filter)
                            }
                    }
                case .search:
                    SearchScreen(model: model)
                case .settings:
                    SettingsView(model: model)
                }
            }
            tabBar
        }
        .overlay(alignment: .bottomTrailing) {
            if tab != .settings {
                fab
            }
        }
        .preferredColorScheme(model.theme.paperIsDark ? .dark : .light)
        .tint(model.theme.accentColor)
        .sheet(isPresented: $model.quickAddPresented) {
            QuickAddView(lists: model.lists,
                         initialListID: model.selectedListID,
                         theme: model.theme) { text, listID in
                model.add(text, to: listID)
            }
            .presentationDetents([.height(190)])
            .presentationBackground(.clear)
        }
        .sheet(isPresented: $newListPresented) {
            NotebookNameSheet(title: t("Новая тетрадка", "New notebook"),
                              placeholder: t("Например: Рабочие", "For example: Work"),
                              theme: model.theme) { name in
                model.addList(named: name)
            }
            .presentationDetents([.height(220)])
            .presentationBackground(.clear)
        }
        .sheet(item: $renameTarget) { list in
            NotebookNameSheet(title: t("Переименовать", "Rename"),
                              placeholder: list.displayName,
                              initialText: list.displayName,
                              theme: model.theme) { name in
                model.renameList(id: list.id, to: name)
            }
            .presentationDetents([.height(220)])
            .presentationBackground(.clear)
        }
        .onAppear {
            // CI/simulator hooks: land on a specific screen without taps.
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-openSettings") { tab = .settings }
            if arguments.contains("-openSearch") { tab = .search }
            if arguments.contains("-openAll") { homePath.append(TaskFilter.all) }
            if arguments.contains("-openQuickAdd") { model.quickAddPresented = true }
        }
    }

    // MARK: - Chrome

    private var tabBar: some View {
        HStack(spacing: 0) {
            tabButton(.lists, symbol: "list.bullet", label: t("Списки", "Lists"))
            tabButton(.search, symbol: "magnifyingglass", label: t("Поиск", "Search"))
            tabButton(.settings, symbol: "slider.horizontal.3", label: t("Настройки", "Settings"))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 4)
        .surfaceCapsule(model.theme, interactive: false)
        .padding(.horizontal, 46)
        .padding(.bottom, 6)
    }

    private func tabButton(_ target: AppTab, symbol: String, label: String) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.18)) { tab = target }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(tab == target
                                 ? model.theme.inkColor
                                 : model.theme.inkColor.opacity(0.38))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var fab: some View {
        Button {
            model.quickAddPresented = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(model.theme.fabGlyphColor)
                .frame(width: 64, height: 64)
                .background(Circle().fill(model.theme.fabColor))
        }
        .buttonStyle(.plain)
        .shadow(color: .black.opacity(0.25), radius: 12, y: 5)
        .padding(.trailing, 22)
        .padding(.bottom, 88)
        .accessibilityLabel(t("Записать задачу", "Add task"))
    }
}

// MARK: - Home: smart lists + notebooks

struct HomeListsView: View {
    @ObservedObject var model: TasksViewModel
    @Binding var newListPresented: Bool
    @Binding var renameTarget: TaskList?

    private var theme: NotebookThemeSettings { model.theme }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                smartCard
                notebooksSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 140)
        }
        .scrollIndicators(.hidden)
        .scrollContentBackground(.hidden)
        .background { ThemedNotebookPaper(theme: theme,
                                          lineSpacing: NotebookLayout.lineSpacing).ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var smartCard: some View {
        VStack(spacing: 0) {
            row(symbol: "checklist",
                title: t("Все", "All"),
                count: model.tasks.count,
                filter: .all,
                isFirst: true)
            separator
            row(symbol: "checkmark.circle",
                title: t("Выполнено", "Completed"),
                count: model.tasks.filter(\.isCrossedOut).count,
                filter: .completed,
                isLast: true)
        }
        .surfaceCard(theme)
    }

    private var notebooksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(t("Мои тетрадки", "My notebooks"))
                    .font(.system(.subheadline, design: theme.fontStyle.design).weight(.semibold))
                    .foregroundStyle(theme.inkColor.opacity(0.55))
                Spacer()
                Button {
                    newListPresented = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.inkColor.opacity(0.55))
                        .padding(6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("Новая тетрадка", "New notebook"))
            }
            .padding(.horizontal, 6)

            VStack(spacing: 0) {
                ForEach(Array(model.lists.enumerated()), id: \.element.id) { index, list in
                    row(symbol: "book.closed",
                        title: list.displayName,
                        count: model.openCount(in: list.id),
                        filter: .list(list.id),
                        isFirst: index == 0,
                        isLast: index == model.lists.count - 1)
                        .contextMenu {
                            Button {
                                renameTarget = list
                            } label: {
                                Label(t("Переименовать", "Rename"), systemImage: "pencil")
                            }
                            if model.lists.count > 1 {
                                Button(role: .destructive) {
                                    model.deleteList(id: list.id)
                                } label: {
                                    Label(t("Удалить тетрадку", "Delete notebook"), systemImage: "trash")
                                }
                            }
                        }
                    if index < model.lists.count - 1 {
                        separator
                    }
                }
            }
            .surfaceCard(theme)
        }
    }

    private var separator: some View {
        Rectangle()
            .fill(theme.inkColor.opacity(0.08))
            .frame(height: 0.8)
            .padding(.leading, 64)
    }

    private func row(symbol: String,
                     title: String,
                     count: Int,
                     filter: TaskFilter,
                     isFirst: Bool = false,
                     isLast: Bool = false) -> some View {
        NavigationLink(value: filter) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(theme.inkColor)
                    .frame(width: 30)
                Text(title)
                    .font(.system(size: 18 * theme.textScale,
                                  weight: .medium,
                                  design: theme.fontStyle.design))
                    .foregroundStyle(theme.inkColor)
                    .lineLimit(1)
                Spacer()
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.inkColor.opacity(0.4))
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.inkColor.opacity(0.3))
            }
            .padding(.horizontal, 18)
            .padding(.top, isFirst ? 20 : 15)
            .padding(.bottom, isLast ? 20 : 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Task list screen

struct TaskListScreen: View {
    @ObservedObject var model: TasksViewModel
    let filter: TaskFilter

    private var theme: NotebookThemeSettings { model.theme }

    private var title: String {
        switch filter {
        case .all: return t("Все", "All")
        case .completed: return t("Выполнено", "Completed")
        case .list(let id): return model.lists.first(where: { $0.id == id })?.displayName ?? DEFAULT_LIST_NAME
        }
    }

    private var tasks: [DictationTask] {
        switch filter {
        case .all: return model.tasks
        case .completed: return model.tasks.filter(\.isCrossedOut)
        case .list(let id): return model.tasks.filter { $0.listID == id }
        }
    }

    /// Only the mixed lists need to say which notebook a line came from.
    private var showsNotebookName: Bool {
        if case .list = filter { return false }
        return true
    }

    var body: some View {
        ZStack {
            if tasks.isEmpty {
                emptyState
            } else {
                // A real List rather than a VStack: swipe-to-delete,
                // the rubber-banding, the full-swipe shortcut and the
                // removal animation are all system behaviour that a
                // hand-rolled gesture only ever approximates.
                List {
                    ForEach(groupedTaskSections(tasks)) { section in
                        Section {
                            ForEach(section.tasks) { task in
                                TaskRow(task: task,
                                        theme: theme,
                                        notebookName: showsNotebookName
                                            ? model.notebookName(of: task)
                                            : nil,
                                        timeLabel: taskTimeLabel(for: task.createdAt)) {
                                    model.toggle(task)
                                }
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(theme.surfaceColor)
                                .listRowSeparatorTint(theme.inkColor.opacity(0.12))
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        model.delete(task)
                                    } label: {
                                        Label(t("Удалить", "Delete"), systemImage: "trash")
                                    }
                                    // Explicit, not inherited: this button's
                                    // title is always white, so its background
                                    // must never follow a light ink colour.
                                    .tint(theme.accentColor)
                                }
                            }
                        } header: {
                            Text(section.title)
                                .font(.system(.subheadline,
                                              design: theme.fontStyle.design).weight(.semibold))
                                .foregroundStyle(theme.inkColor.opacity(0.55))
                                .textCase(nil)
                        }
                    }
                    // Clears the tab bar and the floating button.
                    Color.clear
                        .frame(height: 90)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                .listStyle(.insetGrouped)
                .scrollIndicators(.hidden)
                .scrollContentBackground(.hidden)
                .environment(\.defaultMinListRowHeight, 0)
            }
        }
        // Without an explicit fill the ZStack shrinks to the empty-state
        // label, so the themed paper painted only that patch and the rest
        // of the screen kept the system background.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ThemedNotebookPaper(theme: theme,
                                          lineSpacing: NotebookLayout.lineSpacing).ignoresSafeArea() }
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if case .list(let id) = filter,
               model.tasks.contains(where: { $0.listID == id && $0.isCrossedOut }) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.snappy) { model.clearCrossedOut(in: id) }
                    } label: {
                        Label(t("Убрать вычеркнутое", "Clear crossed out"), systemImage: "eraser")
                    }
                }
            }
        }
        .onAppear {
            if case .list(let id) = filter {
                model.select(listID: id)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "pencil.line")
                .font(.system(size: 34))
                .foregroundStyle(theme.inkColor.opacity(0.3))
            Text(t("Пока пусто", "Nothing here yet"))
                .font(theme.entryFont(base: 20))
                .foregroundStyle(theme.inkColor)
            Text(t("Нажмите «+», чтобы записать первую задачу", "Tap “+” to write your first task"))
                .font(.system(.subheadline, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor.opacity(0.5))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 44)
    }
}

/// One task line: tappable check circle, entry text, hand-drawn pen
/// strikethrough when crossed out.
struct TaskRow: View {
    let task: DictationTask
    let theme: NotebookThemeSettings
    var notebookName: String?
    /// Clock for the notebook page; the mixed lists leave it off.
    var timeLabel: String?
    let onTap: () -> Void

    @State private var strikeProgress: CGFloat = 0

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: task.isCrossedOut ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(task.isCrossedOut
                                     ? theme.strikeColor
                                     : theme.inkColor.opacity(0.35))
                    .frame(width: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(theme.entryFont(base: 17))
                        .foregroundStyle(theme.inkColor.opacity(task.isCrossedOut ? 0.4 : 1))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .overlay {
                            if task.isCrossedOut {
                                PenStrikethrough(progress: strikeProgress, color: theme.strikeColor)
                            }
                        }
                    if let notebookName {
                        Text(notebookName)
                            .font(.system(size: 12, design: theme.fontStyle.design))
                            .foregroundStyle(theme.inkColor.opacity(0.35))
                    }
                }
                Spacer(minLength: 8)
                if let timeLabel {
                    Text(timeLabel)
                        .font(.system(size: 13, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(theme.inkColor.opacity(0.35))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear { strikeProgress = task.isCrossedOut ? 1 : 0 }
        .onChange(of: task.isCrossedOut) { _, crossed in
            if crossed {
                strikeProgress = 0
                withAnimation(.easeOut(duration: 0.35)) { strikeProgress = 1 }
            } else {
                withAnimation(.easeIn(duration: 0.2)) { strikeProgress = 0 }
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: task.isCrossedOut)
    }
}

/// Shared naming sheet for creating and renaming notebooks.
struct NotebookNameSheet: View {
    let title: String
    let placeholder: String
    var initialText = ""
    let theme: NotebookThemeSettings
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(theme.inkColor.opacity(0.3))
                .frame(width: 38, height: 5)
                .padding(.top, 10)

            Text(title)
                .font(.system(.headline, design: theme.fontStyle.design))

            TextField(placeholder, text: $text)
                .font(theme.entryFont(base: 18))
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(save)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .surfaceCard(theme, cornerRadius: 16)
                .padding(.horizontal, 18)

            Button(action: save) {
                Text(t("Сохранить", "Save"))
                    .font(.system(.body, design: theme.fontStyle.design).weight(.semibold))
                    .foregroundStyle(theme.fabGlyphColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(theme.fabColor))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .liquidGlass(cornerRadius: 28)
        .padding(.horizontal, 10)
        .onAppear {
            text = initialText
            focused = true
        }
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed)
        dismiss()
    }
}
