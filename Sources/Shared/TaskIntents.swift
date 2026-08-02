import AppIntents
import Foundation

// This file must be a member of BOTH the app and the widget extension.
// App Intents metadata is extracted per target at build time, and an
// intent with `openAppWhenRun` is continued in the app's own process -
// if only the extension knows it, pressing the control does nothing.

/// Posted by `OpenQuickAddIntent` when it runs inside the app's own
/// process, covering the case where the app is already in memory and no
/// fresh `scenePhase` activation arrives to pick up the stored flag.
extension Notification.Name {
    static let quickAddRequested = Notification.Name("com.wkkkis.rovna.quick-add-requested")
}

// MARK: - Notebook entity

/// A notebook as App Intents sees it - powers the per-widget notebook
/// picker and the Siri "which notebook?" question.
struct TaskListEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Notebook")
    static let defaultQuery = TaskListQuery()

    var id: UUID
    var name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    init(list: TaskList) {
        id = list.id
        name = list.displayName
    }
}

struct TaskListQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [TaskListEntity] {
        TaskStore.shared.loadLists()
            .filter { identifiers.contains($0.id) }
            .map(TaskListEntity.init)
    }

    func suggestedEntities() async throws -> [TaskListEntity] {
        TaskStore.shared.loadLists().map(TaskListEntity.init)
    }

    func defaultResult() async -> TaskListEntity? {
        TaskStore.shared.loadLists().first.map(TaskListEntity.init)
    }
}

// MARK: - Intents

/// Tapping a line in the widget crosses it out (or un-crosses it) right
/// on the lock screen - no unlock, no app launch, the intent runs in
/// the widget process and the timeline reloads.
struct ToggleTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "Cross out task"
    static let isDiscoverable = false
    static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Task")
    var taskID: String

    init() {}

    init(taskID: UUID) {
        self.taskID = taskID.uuidString
    }

    func perform() async throws -> some IntentResult {
        TaskStore.shared.toggle(idString: taskID)
        return .result()
    }
}

/// The lock screen control's action. iOS does not let third-party apps
/// draw over the lock screen, so the closest honest equivalent of "a
/// modal on top of the lock screen" is: the control opens the app
/// (Face ID unlocks in passing) straight into the quick-add sheet.
/// For adding without opening the app at all, see `AddTaskIntent` (Siri).
struct OpenQuickAddIntent: AppIntent {
    static let title: LocalizedStringResource = "Open the add sheet"
    static let description = IntentDescription("Opens quick add for a notebook task")
    static let isDiscoverable = false
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        // Belt and braces, because which process runs this depends on
        // whether the app was already alive: the stored flag survives a
        // cold launch, the notification reaches an app that is already
        // running and so never gets another activation.
        TaskStore.shared.setPendingQuickAdd()
        NotificationCenter.default.post(name: .quickAddRequested, object: nil)
        return .result()
    }
}

/// The true "without opening the app" path, and the engine behind the
/// lock screen modal: put the system Shortcut control on the
/// lock screen pointing at this intent, and pressing it makes Shortcuts
/// draw its own input dialog right over the lock screen - the same
/// trick SyncTasks uses. Works identically via Siri and the Action
/// Button. The empty `text` parameter is what triggers the dialog.
struct AddTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "Add task"
    static let description = IntentDescription("Asks for the text and adds a line without opening the app")
    static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Text", requestValueDialog: "What to write?")
    var text: String

    @Parameter(title: "Notebook")
    var notebook: TaskListEntity?

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$text) to \(\.$notebook)")
    }

    init() {}

    func perform() async throws -> some IntentResult {
        let store = TaskStore.shared
        let listID = notebook?.id

        store.add(text, to: listID)
        // Deliberately no dialog: a confirmation card after the send
        // button is one extra tap on the lock screen for no information.
        return .result()
    }
}
