import SwiftUI

/// The quick-add sheet, matching the reference: a bare input over the
/// keyboard, a notebook chip on the left, a round send button on the
/// right. This is what the lock screen control opens into (in app
/// mode) and what the FAB presents.
struct QuickAddView: View {
    let lists: [TaskList]
    let initialListID: UUID?
    let theme: NotebookThemeSettings
    let onSave: (String, UUID?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var targetListID: UUID?
    @FocusState private var inputFocused: Bool

    private var targetList: TaskList? {
        lists.first { $0.id == targetListID } ?? lists.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField(t("Задача", "Task"), text: $text, axis: .vertical)
                .font(theme.entryFont(base: 20))
                .foregroundStyle(theme.inkColor)
                .lineLimit(1...3)
                .focused($inputFocused)
                .submitLabel(.done)
                .onSubmit(save)
                .padding(.top, 22)
                .padding(.horizontal, 20)

            HStack(spacing: 10) {
                if lists.count > 1 {
                    Menu {
                        ForEach(lists) { list in
                            Button {
                                targetListID = list.id
                            } label: {
                                if list.id == targetList?.id {
                                    Label(list.displayName, systemImage: "checkmark")
                                } else {
                                    Text(list.displayName)
                                }
                            }
                        }
                    } label: {
                        notebookChip
                    }
                    .buttonStyle(.plain)
                } else {
                    notebookChip
                }

                Spacer()

                Button(action: save) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(theme.fabGlyphColor)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(theme.fabColor))
                }
                .buttonStyle(.plain)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.4 : 1)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 28)
        .padding(.horizontal, 8)
        .onAppear {
            targetListID = initialListID ?? lists.first?.id
            inputFocused = true
        }
    }

    private var notebookChip: some View {
        HStack(spacing: 6) {
            Image(systemName: "book.closed")
                .font(.system(size: 13, weight: .medium))
            Text(targetList?.displayName ?? DEFAULT_LIST_NAME)
                .font(.system(size: 14, weight: .medium, design: theme.fontStyle.design))
                .lineLimit(1)
            if lists.count > 1 {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .opacity(0.6)
            }
        }
        .foregroundStyle(theme.inkColor.opacity(0.8))
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .surfaceCapsule(theme)
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed, targetListID)
        dismiss()
    }
}
