import Foundation
import SwiftUI

@MainActor
final class TasksViewModel: ObservableObject {
    @Published private(set) var lists: [TaskList] = []
    @Published private(set) var tasks: [DictationTask] = []
    @Published private(set) var selectedListID: UUID?
    // Appearance is published for instant redraw but persisted on a
    // debounce: a slider drag or a colour-wheel pan emits a value every
    // frame, and writing the App Group plist (with a synchronous flush)
    // plus pinging WidgetKit at 60 Hz blocks the main thread hard enough
    // for the watchdog to kill the app on a real device.
    @Published var theme: NotebookThemeSettings = .default {
        didSet { guard theme != oldValue else { return }; scheduleAppearancePersist() }
    }
    @Published var widgetTheme: WidgetThemeSettings = .default {
        didSet { guard widgetTheme != oldValue else { return }; scheduleAppearancePersist() }
    }
    @Published var quickAddPresented = false
    @Published var settingsPresented = false

    private let store: TaskStore
    private let themeStore: ThemeStore

    init(store: TaskStore = .shared, themeStore: ThemeStore = .shared) {
        self.store = store
        self.themeStore = themeStore
        theme = themeStore.load()
        widgetTheme = themeStore.loadWidget()
        reload()
    }

    // MARK: - Settings passthrough

    var selectedList: TaskList? {
        lists.first { $0.id == selectedListID }
    }

    var visibleTasks: [DictationTask] {
        guard let selectedListID else { return [] }
        return tasks.filter { $0.listID == selectedListID }
    }

    var openCount: Int { visibleTasks.filter { !$0.isCrossedOut }.count }
    var crossedCount: Int { visibleTasks.count - openCount }

    /// Precomputed in `reload()`: the notebooks card asked every row to
    /// rescan the whole task array, which is O(tasks x notebooks) on each
    /// render for a number that only changes when the data does.
    private(set) var openCountByList: [UUID: Int] = [:]

    func openCount(in listID: UUID) -> Int { openCountByList[listID] ?? 0 }

    func notebookName(of task: DictationTask) -> String? {
        guard let listID = task.listID else { return nil }
        return lists.first { $0.id == listID }?.displayName
    }


    func reload() {
        let loadedLists = store.loadLists()
        let loadedTasks = store.load()
        lists = loadedLists
        tasks = loadedTasks

        var counts: [UUID: Int] = [:]
        for task in loadedTasks where !task.isCrossedOut {
            if let listID = task.listID { counts[listID, default: 0] += 1 }
        }
        openCountByList = counts

        let resolved = store.resolvedListID(selectedListID, in: loadedLists)
        guard resolved != selectedListID || store.lastUsedListID != resolved else { return }
        selectedListID = resolved
        store.lastUsedListID = resolved
    }

    func select(listID: UUID) {
        selectedListID = store.resolvedListID(listID)
        store.lastUsedListID = selectedListID
    }

    // MARK: - Notebooks

    func addList(named name: String) {
        guard let list = store.addList(named: name) else { return }
        reload()
        select(listID: list.id)
    }

    func renameList(id: UUID, to name: String) {
        store.renameList(id: id, to: name)
        reload()
    }

    var canDeleteSelectedList: Bool { lists.count > 1 }

    func deleteList(id: UUID) {
        store.deleteList(id: id)
        if selectedListID == id { selectedListID = nil }
        reload()
    }

    // MARK: - Tasks

    func add(_ text: String, to listID: UUID? = nil) {
        store.add(text, to: listID ?? selectedListID)
        reload()
    }

    func toggle(_ task: DictationTask) {
        store.toggle(id: task.id)
        reload()
    }

    func delete(_ task: DictationTask) {
        store.delete(id: task.id)
        reload()
    }

    func clearCrossedOut(in listID: UUID) {
        store.clearCrossedOut(in: listID)
        reload()
    }

    // MARK: - Persistence

    private var appearanceTask: Task<Void, Never>?

    private func scheduleAppearancePersist() {
        appearanceTask?.cancel()
        appearanceTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.persistAppearance()
        }
    }

    /// Writes the pending appearance immediately - called when the app
    /// leaves the foreground so a change made a moment before is never
    /// lost to the debounce.
    func flushAppearance() {
        appearanceTask?.cancel()
        appearanceTask = nil
        persistAppearance()
    }

    private func persistAppearance() {
        themeStore.save(theme)
        themeStore.saveWidget(widgetTheme)
    }

    /// Called on every foreground activation: the lock screen control
    /// leaves a flag instead of drawing UI, and this is where the app
    /// honours it by opening the quick-add sheet.
    func handleActivation() {
        reload()
        if store.consumePendingQuickAdd() {
            quickAddPresented = true
        }
    }
}
