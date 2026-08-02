import AppIntents
import WidgetKit

/// Which notebook a given widget instance shows - set via long-press →
/// "Edit Widget".
///
/// Lives in Shared, not in the widget target, and that is load-bearing:
/// the app resolves this intent when it receives the widget's user
/// activity. Compiled into the extension alone, the app logs
/// "Failed to instantiate type SelectNotebookIntent … does not exist in
/// the process's memory space" and the configuration is lost.
struct SelectNotebookIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Notebook"
    static let description = IntentDescription("Which notebook this widget shows")

    @Parameter(title: "Notebook")
    var notebook: TaskListEntity?

    init() {}
}
