import SwiftUI

/// Search across every notebook. Empty state matches the reference:
/// centered icon, a headline, and a hint under it.
struct SearchScreen: View {
    @ObservedObject var model: TasksViewModel

    @State private var query = ""
    @FocusState private var fieldFocused: Bool

    private var theme: NotebookThemeSettings { model.theme }

    private var results: [DictationTask] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return model.tasks.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            Text(t("Поиск", "Search"))
                .font(.system(.headline, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
                .padding(.top, 14)

            searchField

            if query.trimmingCharacters(in: .whitespaces).isEmpty {
                emptyState
            } else if results.isEmpty {
                noResults
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(results.enumerated()), id: \.element.id) { index, task in
                            TaskRow(task: task,
                                    theme: theme,
                                    notebookName: model.notebookName(of: task)) {
                                model.toggle(task)
                            }
                            if index < results.count - 1 {
                                Rectangle()
                                    .fill(theme.inkColor.opacity(0.08))
                                    .frame(height: 0.8)
                                    .padding(.leading, 66)
                            }
                        }
                    }
                    .surfaceCard(theme)
                    .padding(.bottom, 140)
                }
                .scrollIndicators(.hidden)
                .scrollContentBackground(.hidden)
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(theme.inkColor.opacity(0.45))
            TextField(t("Поиск", "Search"), text: $query)
                .font(.system(size: 17 * theme.textScale, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
                .focused($fieldFocused)
                .submitLabel(.search)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.inkColor.opacity(0.35))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .surfaceCard(theme, cornerRadius: 22)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(theme.inkColor.opacity(0.3))
                .padding(.bottom, 6)
            Text(t("Что найти?", "What to find?"))
                .font(.system(size: 22 * theme.textScale,
                              weight: .bold,
                              design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
            Text(t("Нажмите на поле и введите текст задачи", "Tap the field and type a task"))
                .font(.system(.subheadline, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor.opacity(0.5))
        }
        .frame(maxHeight: .infinity)
        .offset(y: -40)
    }

    private var noResults: some View {
        VStack(spacing: 8) {
            Text(t("Ничего не нашлось", "No matches"))
                .font(theme.entryFont(base: 19))
                .foregroundStyle(theme.inkColor)
            Text(t("По запросу «\(query)» задач нет", "No tasks match “\(query)”"))
                .font(.system(.subheadline, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor.opacity(0.5))
        }
        .frame(maxHeight: .infinity)
        .offset(y: -40)
    }
}
