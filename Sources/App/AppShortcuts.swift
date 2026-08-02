import AppIntents

/// Exactly one shortcut, so the Shortcuts gallery and the lock screen
/// Shortcut picker show a single unambiguous entry. Every other intent
/// is marked `isDiscoverable = false`.
///
/// Phrases are listed in both languages rather than picked at runtime:
/// Siri matches against the whole list, and `AppShortcutPhrase` is
/// resolved when the app is installed, not when a view is drawn, so a
/// `t(...)` call here would freeze whichever language happened to be
/// active at build time.
struct RovnaAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTaskIntent(),
            phrases: [
                "Add a task to \(.applicationName)",
                "Add task in \(.applicationName)",
                "New task in \(.applicationName)",
                "Запиши задачу в \(.applicationName)",
                "Добавь задачу в \(.applicationName)",
            ],
            shortTitle: "Add task",
            systemImageName: "square.and.pencil"
        )
    }
}
