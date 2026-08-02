import SwiftUI

/// Step-by-step guides, one screen per topic. Steps are deliberately
/// literal - exact button names in the order they appear - because the
/// whole flow lives in Apple's apps, not ours, and there is nothing we
/// can automate on the user's behalf.
enum TutorialTopic: String, Identifiable, CaseIterable {
    case lockScreenModal
    case customIcon
    case widgetNotebook

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lockScreenModal: return t("Кнопка на экране блокировки", "Lock screen button")
        case .customIcon:      return t("Своя иконка для кнопки", "A custom icon for it")
        case .widgetNotebook:  return t("Тетрадка в виджете", "Notebook in a widget")
        }
    }

    var subtitle: String {
        switch self {
        case .lockScreenModal:
            return t("Нажатие открывает поле ввода прямо на блокировке, приложение не открывается",
                     "Pressing it opens a text field right on the lock screen, without opening the app")
        case .customIcon:
            return t("Сейчас на кнопке иконка приложения. Вот как поставить любую другую",
                     "The button shows the app icon by default. Here is how to change it")
        case .widgetNotebook:
            return t("Каждый виджет показывает одну тетрадку. Их можно поставить рядом",
                     "Each widget shows one notebook. You can place several side by side")
        }
    }

    /// Short label for the segmented picker at the top.
    var shortTitle: String {
        switch self {
        case .lockScreenModal: return t("Кнопка", "Button")
        case .customIcon:      return t("Иконка", "Icon")
        case .widgetNotebook:  return t("Виджет", "Widget")
        }
    }

    var steps: [TutorialStep] {
        switch self {
        case .lockScreenModal:
            return [
                TutorialStep(
                    symbol: "app.badge.checkmark",
                    title: t("Откройте «Команды»", "Open Shortcuts"),
                    text: t("Приложение «Команды» уже есть на iPhone. Кнопка ниже откроет его. Внизу выберите вкладку «Команды».", "The Shortcuts app is already on your iPhone. The button below opens it. Pick the Shortcuts tab at the bottom.")
                ),
                TutorialStep(
                    symbol: "plus.square",
                    title: t("Создайте команду", "Create a shortcut"),
                    text: t("Нажмите «+» справа вверху -> «Добавить действие» -> в поиске наберите «Записать задачу» -> выберите действие из Rovna.", "Tap “+” in the top right -> “Add Action” -> search for “Add task” -> pick the action from Rovna.")
                ),
                TutorialStep(
                    symbol: "textformat",
                    title: t("Оставьте поле «Текст» пустым", "Leave the Text field empty"),
                    text: t("Именно пустое поле заставляет iPhone спросить «Что записать?». Если хотите, нажмите на «Тетрадка» в действии и выберите, куда записывать.", "An empty field is what makes iPhone ask “What to write?”. Optionally tap “Notebook” in the action to choose where it goes.")
                ),
                TutorialStep(
                    symbol: "checkmark.circle",
                    title: t("Назовите и сохраните", "Name it and save"),
                    text: t("Нажмите на название вверху -> «Переименовать» -> например «Записать». Затем «Готово».", "Tap the name at the top -> “Rename” -> for example “Add”. Then “Done”.")
                ),
                TutorialStep(
                    symbol: "lock.iphone",
                    title: t("Поставьте на блокировку", "Put it on the lock screen"),
                    text: t("Зажмите экран блокировки -> «Настроить» -> «Экран блокировки». Нажмите «−» на фонарике, потом «+» на пустом месте.", "Press and hold the lock screen -> “Customize” -> “Lock Screen”. Tap “−” on the flashlight, then “+” on the empty slot.")
                ),
                TutorialStep(
                    symbol: "hand.tap",
                    title: t("Выберите команду", "Pick your shortcut"),
                    text: t("В списке найдите «Быстрая команда» -> выберите свою команду «Записать» -> «Готово». Зажмите кнопку, появится поле ввода.", "Find “Shortcut” in the list -> pick your “Add” shortcut -> “Done”. Press and hold the button and the text field appears.")
                ),
            ]
        case .customIcon:
            return [
                TutorialStep(
                    symbol: "square.grid.2x2",
                    title: t("Откройте свою команду", "Open your shortcut"),
                    text: t("«Команды» -> вкладка «Команды» -> нажмите «…» в углу плитки вашей команды.", "Shortcuts -> the Shortcuts tab -> tap “…” in the corner of your shortcut’s tile.")
                ),
                TutorialStep(
                    symbol: "paintpalette",
                    title: t("Нажмите на иконку у названия", "Tap the icon next to the name"),
                    text: t("Вверху экрана, слева от имени команды, есть квадратик с картинкой. Нажмите на него.", "At the top of the screen, left of the shortcut’s name, there is a small square with a picture. Tap it.")
                ),
                TutorialStep(
                    symbol: "sparkles",
                    title: t("Выберите цвет и символ", "Pick a colour and a glyph"),
                    text: t("Вкладка «Цвет» задаёт фон, вкладка «Глиф» - сам значок. Для задач подойдут «карандаш», «галочка» или «список».", "The Color tab sets the background, the Glyph tab the symbol itself. A pencil, a checkmark or a list all suit tasks.")
                ),
                TutorialStep(
                    symbol: "arrow.clockwise",
                    title: t("Обновите кнопку", "Refresh the button"),
                    text: t("Нажмите «Готово». Если на блокировке осталась старая иконка, уберите кнопку через «Настроить» и добавьте заново.", "Tap “Done”. If the lock screen still shows the old icon, remove the button via “Customize” and add it again.")
                ),
            ]
        case .widgetNotebook:
            return [
                TutorialStep(
                    symbol: "rectangle.stack.badge.plus",
                    title: t("Добавьте виджет", "Add the widget"),
                    text: t("Зажмите пустое место на домашнем экране -> «+» вверху слева -> найдите Rovna -> выберите размер -> «Добавить виджет».", "Press and hold an empty spot on the Home Screen -> “+” at the top left -> find Rovna -> pick a size -> “Add Widget”.")
                ),
                TutorialStep(
                    symbol: "hand.tap",
                    title: t("Откройте настройку виджета", "Open the widget's settings"),
                    text: t("Зажмите сам виджет и выберите «Изменить виджет». Появится строка «Тетрадка».", "Press and hold the widget itself and choose “Edit Widget”. A “Notebook” row appears.")
                ),
                TutorialStep(
                    symbol: "book.closed",
                    title: t("Выберите тетрадку", "Pick the notebook"),
                    text: t("Нажмите на «Тетрадка» и выберите нужную из списка. Нажмите мимо виджета, чтобы закрыть.", "Tap “Notebook” and choose one from the list. Tap outside the widget to close.")
                ),
                TutorialStep(
                    symbol: "square.on.square",
                    title: t("Повторите для второй", "Repeat for a second one"),
                    text: t("Добавьте ещё один виджет и выберите в нём другую тетрадку. Так рядом видно, например, «Дом» и «Работу».", "Add another widget and pick a different notebook in it. That way “Home” and “Work” sit side by side.")
                ),
            ]
        }
    }

    var footnotes: [String] {
        switch self {
        case .lockScreenModal:
            return [
                t("Готовое действие «Записать задачу» есть в «Командах» и без создания своей команды, но своя команда нужна, чтобы задать иконку и тетрадку.", "The “Add task” action exists in Shortcuts without creating anything, but your own shortcut is what lets you set the icon and the notebook."),
                t("Если iPhone требует разблокировку: Настройки -> Face ID и код-пароль -> «Доступ с блокировкой экрана» -> включите «Команды».", "If iPhone asks you to unlock: Settings -> Face ID & Passcode -> “Allow Access When Locked” -> turn on Shortcuts."),
                t("Ту же команду можно повесить на боковую кнопку действия: Настройки -> «Кнопка действия».", "The same shortcut works on the Action Button: Settings -> Action Button."),
            ]
        case .customIcon:
            return [
                t("Иконку берёт сама команда, поэтому у кнопки приложения её сменить нельзя, только у своей команды.", "The icon comes from the shortcut, so the app’s own control can’t change it - only your shortcut can."),
                t("Сделайте по команде на каждую тетрадку с разными значками, получатся разные кнопки.", "Make one shortcut per notebook with different glyphs and you get separate buttons."),
            ]
        case .widgetNotebook:
            return [
                t("Виджет на экране блокировки (под часами) настраивается так же: «Настроить» -> нажать на виджет -> «Тетрадка».", "A lock screen widget (under the clock) works the same way: “Customize” -> tap the widget -> “Notebook”."),
                t("Внешний вид виджета - размер чекбоксов, текст, фон и цвета - настраивается во вкладке «Виджет».", "The widget's look - checkbox size, text, background and colours - lives in the “Widget” tab."),
            ]
        }
    }
}

struct TutorialStep {
    let symbol: String
    let title: String
    let text: String
}

struct TutorialView: View {
    let topic: TutorialTopic
    let theme: NotebookThemeSettings

    @Environment(\.openURL) private var openURL
    @State private var selected: TutorialTopic

    init(topic: TutorialTopic, theme: NotebookThemeSettings) {
        self.topic = topic
        self.theme = theme
        _selected = State(initialValue: topic)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                header

                Picker(t("Тема", "Topic"), selection: $selected) {
                    ForEach(TutorialTopic.allCases) { item in
                        Text(item.shortTitle).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, 2)

                ForEach(Array(selected.steps.enumerated()), id: \.offset) { index, step in
                    stepCard(number: index + 1, step: step)
                }

                Button {
                    openURL(URL(string: "shortcuts://")!)
                } label: {
                    Label(t("Открыть «Команды»", "Open Shortcuts"), systemImage: "arrow.up.forward.app")
                        .font(.system(.body, design: theme.fontStyle.design).weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .surfaceCapsule(theme)
                .padding(.top, 4)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(selected.footnotes, id: \.self) { note in
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(theme.inkColor.opacity(0.45))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, 6)
                .padding(.horizontal, 6)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .scrollContentBackground(.hidden)
        .background(ThemedNotebookPaper(theme: theme).ignoresSafeArea())
        .preferredColorScheme(theme.paperIsDark ? .dark : .light)
    }

    private var header: some View {
        VStack(spacing: 6) {
            Capsule()
                .fill(theme.inkColor.opacity(0.3))
                .frame(width: 38, height: 5)
                .padding(.top, 10)
            Text(selected.title)
                .font(.system(size: 21 * theme.textScale,
                              weight: .bold,
                              design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
            Text(selected.subtitle)
                .font(.system(.subheadline, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor.opacity(0.55))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
        }
    }

    private func stepCard(number: Int, step: TutorialStep) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Text("\(number)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(theme.fabGlyphColor)
                .frame(width: 28, height: 28)
                .background(Circle().fill(theme.fabColor))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    Image(systemName: step.symbol)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(theme.strikeColor)
                    Text(step.title)
                        .font(.system(.headline, design: theme.fontStyle.design))
                        .foregroundStyle(theme.inkColor)
                }
                Text(step.text)
                    .font(.system(size: 15 * theme.textScale, design: theme.fontStyle.design))
                    .foregroundStyle(theme.inkColor.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(15)
        .surfaceCard(theme)
    }
}
