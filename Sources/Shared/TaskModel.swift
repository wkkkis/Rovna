import Foundation

// Mirrors the desktop app's task model - same JSON keys, same status raw
// values, same default Date coding - so a future sync layer can move
// boards between macOS and iOS without a migration step. `listID` is a
// mobile-only optional addition: old JSON (and desktop JSON) simply
// decodes it as nil.

let DICTATION_TASKS_MAX_COUNT = 300
let DICTATION_TASK_TITLE_MAX_LENGTH = 400
let TASK_LISTS_MAX_COUNT = 30
let TASK_LIST_NAME_MAX_LENGTH = 40

/// Names the app itself created, in every language it has shipped.
/// Used to recognise an untouched default notebook in stored data that
/// predates the `isDefault` flag.
let DEFAULT_LIST_NAME_VARIANTS: Set<String> = ["Тетрадка", "Notebook"]

/// One notebook: "Home", "Work"... Tasks reference a list by id.
struct TaskList: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    let createdAt: Date
    /// True while the notebook still carries the name the app gave it.
    /// Its title is then rendered in the phone's language instead of the
    /// stored string - otherwise the very first notebook keeps whatever
    /// language was current at install time, forever.
    var isDefault: Bool

    init(id: UUID = UUID(),
         name: String,
         createdAt: Date = Date(),
         isDefault: Bool = false) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.isDefault = isDefault
    }

    /// Older stored notebooks have no flag; recognise them by name.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        isDefault = try container.decodeIfPresent(Bool.self, forKey: .isDefault)
            ?? DEFAULT_LIST_NAME_VARIANTS.contains(name)
    }

    /// What the user sees. A renamed notebook keeps its own text.
    var displayName: String { isDefault ? DEFAULT_LIST_NAME : name }
}

enum DictationTaskStatus: String, Codable, CaseIterable {
    case todo
    case inProgress = "in_progress"
    case done
}

struct DictationTask: Codable, Equatable, Identifiable {
    let id: UUID
    var title: String
    var status: DictationTaskStatus
    let createdAt: Date
    var updatedAt: Date
    var listID: UUID?

    init(id: UUID = UUID(),
         title: String,
         status: DictationTaskStatus = .todo,
         createdAt: Date = Date(),
         updatedAt: Date? = nil,
         listID: UUID? = nil) {
        self.id = id
        self.title = title
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.listID = listID
    }

    var isCrossedOut: Bool { status == .done }
}

/// Collapses whitespace and caps the length so one saved line stays one
/// notebook line.
func dictationTaskTitle(fromText text: String,
                        maximumLength: Int = DICTATION_TASK_TITLE_MAX_LENGTH) -> String {
    let flattened = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    guard !flattened.isEmpty, maximumLength > 0 else { return "" }
    guard flattened.count > maximumLength else { return flattened }
    return String(flattened.prefix(maximumLength)).trimmingCharacters(in: .whitespaces) + "…"
}

func normalizedTaskListName(_ name: String) -> String {
    let flattened = name.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    guard flattened.count > TASK_LIST_NAME_MAX_LENGTH else { return flattened }
    return String(flattened.prefix(TASK_LIST_NAME_MAX_LENGTH)).trimmingCharacters(in: .whitespaces)
}

func normalizedDictationTasks(_ tasks: [DictationTask],
                              maximumCount: Int = DICTATION_TASKS_MAX_COUNT) -> [DictationTask] {
    guard maximumCount > 0 else { return [] }
    var seen = Set<UUID>()
    var cleaned: [DictationTask] = []
    for task in tasks {
        let title = dictationTaskTitle(fromText: task.title)
        guard !title.isEmpty, seen.insert(task.id).inserted else { continue }
        cleaned.append(DictationTask(id: task.id,
                                     title: title,
                                     status: task.status,
                                     createdAt: task.createdAt,
                                     updatedAt: task.updatedAt,
                                     listID: task.listID))
        if cleaned.count == maximumCount { break }
    }
    return cleaned
}

func normalizedTaskLists(_ lists: [TaskList],
                         maximumCount: Int = TASK_LISTS_MAX_COUNT) -> [TaskList] {
    guard maximumCount > 0 else { return [] }
    var seen = Set<UUID>()
    var cleaned: [TaskList] = []
    for list in lists {
        let name = normalizedTaskListName(list.name)
        guard !name.isEmpty, seen.insert(list.id).inserted else { continue }
        cleaned.append(TaskList(id: list.id,
                                name: name,
                                createdAt: list.createdAt,
                                isDefault: list.isDefault))
        if cleaned.count == maximumCount { break }
    }
    return cleaned
}
