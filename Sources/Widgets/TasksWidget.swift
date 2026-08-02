import AppIntents
import SwiftUI
import WidgetKit

// The notebook widget, one per notebook: long-press the widget →
// "Edit Widget" -> pick which notebook it shows. Two lock screen
// widgets side by side give Work and Home at a glance.
// Every line is a Button with an AppIntent, so tapping crosses the
// task out in place - including on the lock screen, where the intent
// is allowed to run without unlock.

struct TasksEntry: TimelineEntry {
    let date: Date
    let listName: String
    let tasks: [DictationTask]
    let theme: NotebookThemeSettings
    let widgetTheme: WidgetThemeSettings
}

struct TasksProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TasksEntry {
        TasksEntry(date: Date(),
                   listName: DEFAULT_LIST_NAME,
                   tasks: [
                       DictationTask(title: t("купить молоко", "buy milk")),
                       DictationTask(title: t("позвонить маме", "call mum"), status: .done),
                       DictationTask(title: t("задеплоить staging", "deploy staging")),
                   ],
                   theme: ThemeStore.shared.load(),
                   widgetTheme: ThemeStore.shared.loadWidget())
    }

    func snapshot(for configuration: SelectNotebookIntent, in context: Context) async -> TasksEntry {
        context.isPreview ? placeholder(in: context) : entry(for: configuration)
    }

    func timeline(for configuration: SelectNotebookIntent, in context: Context) async -> Timeline<TasksEntry> {
        // Data changes come through WidgetCenter reloads from the store,
        // so the timeline itself never needs to expire.
        Timeline(entries: [entry(for: configuration)], policy: .never)
    }

    private func entry(for configuration: SelectNotebookIntent) -> TasksEntry {
        let store = TaskStore.shared
        let listID = store.resolvedListID(configuration.notebook?.id)
        let name = store.loadLists().first(where: { $0.id == listID })?.displayName ?? DEFAULT_LIST_NAME
        return TasksEntry(date: Date(),
                          listName: name,
                          tasks: store.tasks(in: listID),
                          theme: ThemeStore.shared.load(),
                   widgetTheme: ThemeStore.shared.loadWidget())
    }
}

/// Keeps the notebook's own order, exactly as the app shows it.
///
/// Sorting open lines first looked reasonable but meant a widget with
/// four unfinished tasks never rendered a crossed-out one at all - the
/// strikethrough the settings preview advertises simply never appeared.
/// A paper notebook doesn't reshuffle itself either.
func widgetVisibleTasks(_ tasks: [DictationTask], limit: Int) -> [DictationTask] {
    Array(tasks.prefix(limit))
}

struct TasksWidgetEntryView: View {
    var entry: TasksEntry
    @Environment(\.widgetFamily) private var family

    private var theme: NotebookThemeSettings { entry.theme }
    private var widgetTheme: WidgetThemeSettings { entry.widgetTheme }

    private var rowLimit: Int {
        switch family {
        case .accessoryRectangular: return 2
        case .systemSmall: return 4
        case .systemMedium: return 4
        case .systemLarge: return 9
        default: return 4
        }
    }

    private var isAccessory: Bool { family == .accessoryRectangular }

    var body: some View {
        let visible = widgetVisibleTasks(entry.tasks, limit: rowLimit)
        VStack(alignment: .leading, spacing: (isAccessory ? 1 : 4) * widgetTheme.rowSpacing) {
            if widgetTheme.showNotebookName {
                nameRow
            }
            if visible.isEmpty {
                emptyView
            } else {
                ForEach(visible) { task in
                    Button(intent: ToggleTaskIntent(taskID: task.id)) {
                        WidgetTaskRow(task: task,
                                      theme: theme,
                                      widgetTheme: widgetTheme,
                                      isAccessory: isAccessory)
                    }
                    .buttonStyle(.plain)
                }
                if !isAccessory {
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { background }
    }

    /// Lock screen widgets are always drawn on the system's own
    /// material, so a background is only meaningful on the home screen.
    @ViewBuilder
    private var background: some View {
        if isAccessory {
            Color.clear
        } else {
            switch widgetTheme.backgroundStyle {
            case .app:
                ThemedNotebookPaper(theme: theme, lineSpacing: 24)
            case .custom:
                widgetTheme.backgroundColor
            case .clear:
                Color.clear
            }
        }
    }

    /// With several notebook widgets side by side, the name is what
    /// tells them apart.
    private var nameRow: some View {
        HStack(spacing: 4) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: isAccessory ? 9 : 10))
            Text(entry.listName)
                .font(.system(size: isAccessory ? 11 : 11.5, weight: .semibold, design: .rounded))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(isAccessory
                         ? AnyShapeStyle(.secondary)
                         : AnyShapeStyle(widgetTheme.ink(appTheme: theme).opacity(0.6)))
    }

    private var emptyView: some View {
        HStack(spacing: 5) {
            Image(systemName: "pencil.line")
            Text(t("страница пуста", "page is empty"))
                .font(.system(size: 12, design: .rounded))
        }
        // Derived from the widget's own ink, never `.secondary`: a system
        // colour keeps its own contrast against the system background and
        // disappeared on a light custom one.
        .foregroundStyle(isAccessory
                         ? AnyShapeStyle(.primary.opacity(0.6))
                         : AnyShapeStyle(widgetTheme.ink(appTheme: theme).opacity(0.55)))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetURL(URL(string: "rovna://add"))
    }
}

struct TasksWidget: Widget {
    static let kind = TASKS_WIDGET_KIND

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind,
                               intent: SelectNotebookIntent.self,
                               provider: TasksProvider()) { entry in
            TasksWidgetEntryView(entry: entry)
        }
        .configurationDisplayName(t("Тетрадка", "Notebook"))
        .description(t("Задачи одной тетрадки: нажмите строку - вычеркнется. Долгое нажатие -> «Изменить виджет», чтобы выбрать тетрадку.", "Tasks from one notebook: tap a line to cross it out. Long-press -> “Edit Widget” to pick the notebook."))
        .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium, .systemLarge])
    }
}
