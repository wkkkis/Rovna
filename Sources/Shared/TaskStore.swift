import Foundation
import WidgetKit

// One store shared by the app, the widgets, and the lock screen control
// through an App Group. UserDefaults is the right size for a personal
// notebook (capped at 300 lines / 30 notebooks) and is synchronously
// readable from a widget's timeline provider - no file coordination.

let APP_GROUP_ID = "group.com.wkkkis.rovna"
let TASKS_STORAGE_KEY = "dictation_tasks_v1"
let TASK_LISTS_STORAGE_KEY = "task_lists_v1"
let LAST_USED_LIST_KEY = "last_used_list_v1"
let PENDING_QUICK_ADD_KEY = "pending_quick_add_v1"
var DEFAULT_LIST_NAME: String { t("Тетрадка", "Notebook") }

/// Declared here rather than on `TasksWidget` so the app can reload just
/// this widget kind without importing the extension's types.
let TASKS_WIDGET_KIND = "com.wkkkis.rovna.tasks"

/// One reload path for the whole app: targets the single widget kind
/// rather than every kind in the bundle.
func reloadTaskWidgets() {
    WidgetCenter.shared.reloadTimelines(ofKind: TASKS_WIDGET_KIND)
}

struct TaskStore {
    static var shared: TaskStore { TaskStore() }

    private let storage: SharedStorage

    init(storage: SharedStorage = .shared) {
        self.storage = storage
    }

    // MARK: - Notebooks

    /// Never returns an empty array: the first read after install (or
    /// after updating from the single-notebook version) creates the
    /// default notebook and adopts any tasks that predate notebooks.
    func loadLists() -> [TaskList] {
        if let data = storage.data(forKey: TASK_LISTS_STORAGE_KEY),
           let decoded = try? JSONDecoder().decode([TaskList].self, from: data) {
            let cleaned = normalizedTaskLists(decoded)
            if !cleaned.isEmpty { return cleaned }
        }
        let fallback = TaskList(name: DEFAULT_LIST_NAME, isDefault: true)
        saveLists([fallback])
        adoptOrphanTasks(into: fallback.id)
        return [fallback]
    }

    func saveLists(_ lists: [TaskList]) {
        let cleaned = normalizedTaskLists(lists)
        if let data = try? JSONEncoder().encode(cleaned) {
            storage.set(data, forKey: TASK_LISTS_STORAGE_KEY)
        }
        reloadTaskWidgets()
    }

    @discardableResult
    func addList(named name: String) -> TaskList? {
        let cleaned = normalizedTaskListName(name)
        guard !cleaned.isEmpty else { return nil }
        let lists = loadLists()
        guard lists.count < TASK_LISTS_MAX_COUNT else { return nil }
        let list = TaskList(name: cleaned)
        saveLists(lists + [list])
        return list
    }

    func renameList(id: UUID, to name: String) {
        let cleaned = normalizedTaskListName(name)
        guard !cleaned.isEmpty else { return }
        var lists = loadLists()
        guard let index = lists.firstIndex(where: { $0.id == id }) else { return }
        lists[index].name = cleaned
        // Renaming makes the text the user's own, so stop translating it.
        lists[index].isDefault = false
        saveLists(lists)
    }

    /// Deleting a notebook tears out its page: the tasks on it go too.
    func deleteList(id: UUID) {
        let lists = loadLists()
        guard lists.count > 1 else { return }
        saveLists(lists.filter { $0.id != id })
        save(load().filter { $0.listID != id })
    }

    /// The notebook the quick-add sheet and Siri write into by default -
    /// the one the user had open last.
    var lastUsedListID: UUID? {
        get {
            guard let raw = storage.string(forKey: LAST_USED_LIST_KEY) else { return nil }
            return UUID(uuidString: raw)
        }
        nonmutating set {
            if let newValue {
                storage.set(newValue.uuidString, forKey: LAST_USED_LIST_KEY)
            } else {
                storage.remove(key: LAST_USED_LIST_KEY)
            }
        }
    }

    /// Resolves a possibly-stale notebook id to one that exists.
    func resolvedListID(_ requested: UUID? = nil) -> UUID {
        resolvedListID(requested, in: loadLists())
    }

    /// Same, but for callers that already hold the notebooks - saves a
    /// decode on the hot path where every tap refreshes the model.
    func resolvedListID(_ requested: UUID?, in lists: [TaskList]) -> UUID {
        guard !lists.isEmpty else { return UUID() }
        if let requested, lists.contains(where: { $0.id == requested }) { return requested }
        if let last = lastUsedListID, lists.contains(where: { $0.id == last }) { return last }
        return lists[0].id
    }

    // MARK: - Tasks

    func load() -> [DictationTask] {
        guard let data = storage.data(forKey: TASKS_STORAGE_KEY),
              let decoded = try? JSONDecoder().decode([DictationTask].self, from: data) else {
            return []
        }
        return normalizedDictationTasks(decoded)
    }

    func tasks(in listID: UUID) -> [DictationTask] {
        load().filter { $0.listID == listID }
    }

    func save(_ tasks: [DictationTask]) {
        let cleaned = normalizedDictationTasks(tasks)
        if cleaned.isEmpty {
            storage.remove(key: TASKS_STORAGE_KEY)
        } else if let data = try? JSONEncoder().encode(cleaned) {
            storage.set(data, forKey: TASKS_STORAGE_KEY)
        }
        reloadTaskWidgets()
    }

    @discardableResult
    func add(_ text: String, to listID: UUID? = nil) -> DictationTask? {
        let title = dictationTaskTitle(fromText: text)
        guard !title.isEmpty else { return nil }
        let resolved = resolvedListID(listID)
        let task = DictationTask(title: title, listID: resolved)
        save([task] + load())
        lastUsedListID = resolved
        return task
    }

    /// The notebook gesture: tapping a line flips it between written and
    /// crossed out. `.inProgress` (a desktop-only state) counts as open.
    func toggle(id: UUID) {
        var tasks = load()
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].status = tasks[index].isCrossedOut ? .todo : .done
        tasks[index].updatedAt = Date()
        save(tasks)
    }

    func toggle(idString: String) {
        guard let id = UUID(uuidString: idString) else { return }
        toggle(id: id)
    }

    func delete(id: UUID) {
        save(load().filter { $0.id != id })
    }

    func clearCrossedOut(in listID: UUID) {
        save(load().filter { !($0.isCrossedOut && $0.listID == listID) })
    }

    /// Tasks saved before notebooks existed have no listID; hand them to
    /// the default notebook exactly once, at migration time.
    private func adoptOrphanTasks(into listID: UUID) {
        var tasks = load()
        var changed = false
        for index in tasks.indices where tasks[index].listID == nil {
            tasks[index].listID = listID
            changed = true
        }
        if changed { save(tasks) }
    }

    // MARK: - Quick add flag

    // The lock screen control can't draw UI of its own, so it leaves a
    // flag for the app to find on activation and opens the app.
    func setPendingQuickAdd() {
        storage.set(true, forKey: PENDING_QUICK_ADD_KEY)
    }

    func consumePendingQuickAdd() -> Bool {
        let pending = storage.bool(forKey: PENDING_QUICK_ADD_KEY)
        if pending {
            storage.remove(key: PENDING_QUICK_ADD_KEY)
        }
        return pending
    }
}
