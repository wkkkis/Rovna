import SwiftUI

/// Settings tab. Two segments up top: "Screen" styles the app itself,
/// "Widget" styles the lock/home screen widgets independently, plus a
/// shared section for the lock screen button.
struct SettingsView: View {
    @ObservedObject var model: TasksViewModel

    enum Section: String, CaseIterable, Identifiable {
        case screen, widget
        var id: String { rawValue }
        var displayName: String { self == .screen ? t("Экран", "Screen") : t("Виджет", "Widget") }
    }

    @State private var section: Section = .screen
    @State private var tutorial: TutorialTopic?

    private var theme: NotebookThemeSettings { model.theme }
    private var themeBinding: Binding<NotebookThemeSettings> { $model.theme }
    private var widgetBinding: Binding<WidgetThemeSettings> { $model.widgetTheme }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text(t("Настройки", "Settings"))
                    .font(.system(.headline, design: theme.fontStyle.design))
                    .foregroundStyle(theme.inkColor)
                    .padding(.top, 14)

                Picker(t("Раздел", "Section"), selection: $section) {
                    ForEach(Section.allCases) { item in
                        Text(item.displayName).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                switch section {
                case .screen:
                    fontCard
                    paperCard
                    colorsCard
                case .widget:
                    widgetHowToCard
                    widgetPreviewCard
                    widgetBackgroundCard
                    widgetColorsCard
                    widgetCheckboxCard
                    widgetTextCard
                    widgetContentCard
                }

                if !SharedStorage.isShared {
                    appGroupWarningCard
                }
                lockScreenCard
                resetCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 140)
        }
        .scrollIndicators(.hidden)
        .scrollContentBackground(.hidden)
        .sheet(item: $tutorial) { topic in
            TutorialView(topic: topic, theme: theme)
                .presentationDetents([.large])
        }
        .onAppear {
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-openTutorial") { tutorial = .lockScreenModal }
            if arguments.contains("-openWidgetSettings") { section = .widget }
        }
    }

    // MARK: - Building blocks

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(.subheadline, design: theme.fontStyle.design).weight(.semibold))
                .foregroundStyle(theme.inkColor.opacity(0.55))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .surfaceCard(theme)
    }

    private func slider(_ title: String,
                        value: Binding<Double>,
                        range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(.subheadline, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor.opacity(0.8))
            Slider(value: value, in: range, step: 0.05)
        }
    }

    // MARK: - Screen

    private var fontCard: some View {
        card(t("Шрифт", "Font")) {
            Picker(t("Шрифт", "Font"), selection: themeBinding.fontStyle) {
                ForEach(NotebookFontStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 12) {
                Text("Аа")
                    .font(.system(size: 15 * theme.textScale, design: theme.fontStyle.design))
                Slider(value: themeBinding.textScale, in: 0.85...1.3, step: 0.05)
                Text("Аа")
                    .font(.system(size: 24 * theme.textScale, design: theme.fontStyle.design))
            }
            .foregroundStyle(theme.inkColor)
        }
    }

    private var paperCard: some View {
        card(t("Фон", "Background")) {
            Picker(t("Стиль", "Style"), selection: themeBinding.paperStyle) {
                ForEach(NotebookPaperStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var colorsCard: some View {
        card(t("Цвета", "Colours")) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(NotebookPreset.all) { preset in
                        presetSwatch(preset)
                    }
                }
                .padding(.vertical, 2)
            }

            colorRow(t("Фон", "Background"), hex: themeBinding.paperHex)
            colorRow(t("Текст", "Text"), hex: themeBinding.inkHex)
            colorRow(t("Зачёркивание", "Strikethrough"), hex: themeBinding.strikeHex)
        }
    }

    private func presetSwatch(_ preset: NotebookPreset) -> some View {
        let active = theme.paperHex == preset.paperHex && theme.inkHex == preset.inkHex
        return Button {
            withAnimation(.snappy) { model.theme.apply(preset) }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .fill(Color(hex: preset.paperHex) ?? .white)
                        .frame(width: 40, height: 40)
                        .overlay(Circle().strokeBorder(theme.inkColor.opacity(0.2)))
                    Text("Аа")
                        .font(.system(size: 15, design: .rounded))
                        .foregroundStyle(Color(hex: preset.inkHex) ?? .black)
                }
                .overlay(alignment: .topTrailing) {
                    if active {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(theme.strikeColor)
                            .offset(x: 4, y: -3)
                    }
                }
                Text(preset.name)
                    .font(.caption2)
                    .foregroundStyle(theme.inkColor.opacity(0.5))
            }
        }
        .buttonStyle(.plain)
    }

    private func colorRow(_ title: String, hex: Binding<String>) -> some View {
        ColorPicker(selection: Binding(
            get: { Color(hex: hex.wrappedValue) ?? .white },
            set: { hex.wrappedValue = $0.hexString }
        ), supportsOpacity: false) {
            Text(title)
                .font(.system(.body, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
        }
    }

    // MARK: - Widget

    /// Live miniature of a home screen widget so the sliders have
    /// something to move.
    /// Fixed ids on purpose: building these inline in `body` handed
    /// SwiftUI a new identity for every row on every frame, so a slider
    /// drag rebuilt the whole preview subtree continuously.
    private static let previewSample: [DictationTask] = {
        let stamp = Date(timeIntervalSince1970: 0)
        func task(_ index: Int, _ title: String, _ status: DictationTaskStatus) -> DictationTask {
            DictationTask(id: UUID(uuidString: "00000000-0000-0000-0000-00000000000\(index)")!,
                          title: title,
                          status: status,
                          createdAt: stamp)
        }
        return [
            task(1, t("купить молоко", "buy milk"), .todo),
            task(2, t("позвонить маме", "call mum"), .done),
            task(3, t("задеплоить staging", "deploy staging"), .todo),
        ]
    }()

    /// The widget's most-asked question, answered where the widget is
    /// being configured rather than buried in the lock screen section.
    private var widgetHowToCard: some View {
        card(t("Как поставить виджет", "How to add a widget")) {
            Text(t("Каждый виджет показывает одну тетрадку. Можно поставить несколько рядом - по одной на каждую.",
                   "Each widget shows a single notebook. Place several side by side, one per notebook."))
                .font(.footnote)
                .foregroundStyle(theme.inkColor.opacity(0.55))
            Button {
                tutorial = .widgetNotebook
            } label: {
                Label(t("Показать по шагам", "Show me the steps"), systemImage: "rectangle.stack.badge.plus")
                    .font(.system(.body, design: theme.fontStyle.design).weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
            }
            .surfaceCapsule(theme)
        }
    }

    private var widgetPreviewCard: some View {
        card(t("Как выглядит виджет", "Widget preview")) {
            let sample = Self.previewSample
            VStack(alignment: .leading,
                   spacing: 4 * model.widgetTheme.rowSpacing) {
                if model.widgetTheme.showNotebookName {
                    HStack(spacing: 4) {
                        Image(systemName: "book.closed.fill").font(.system(size: 10))
                        Text(model.selectedList?.displayName ?? DEFAULT_LIST_NAME)
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(previewInk.opacity(0.6))
                }
                ForEach(model.widgetTheme.showCompleted
                        ? sample
                        : sample.filter { !$0.isCrossedOut }) { task in
                    // Literally the widget's own row view, so the
                    // preview cannot drift from what ships.
                    WidgetTaskRow(task: task,
                                  theme: theme,
                                  widgetTheme: model.widgetTheme)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(previewBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(theme.inkColor.opacity(0.12))
            )
        }
    }

    private var previewInk: Color { model.widgetTheme.ink(appTheme: theme) }

    @ViewBuilder
    private var previewBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        switch model.widgetTheme.backgroundStyle {
        case .app:    shape.fill(theme.paperColor)
        case .custom: shape.fill(model.widgetTheme.backgroundColor)
        case .clear:  shape.fill(.clear).overlay(shape.strokeBorder(theme.inkColor.opacity(0.15)))
        }
    }

    private var widgetBackgroundCard: some View {
        card(t("Фон виджета", "Widget background")) {
            Picker(t("Фон", "Background"), selection: widgetBinding.backgroundStyle) {
                ForEach(WidgetBackgroundStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            if model.widgetTheme.backgroundStyle == .custom {
                colorRow(t("Цвет фона", "Background colour"), hex: widgetBinding.backgroundHex)
            }
        }
    }

    private var widgetColorsCard: some View {
        card(t("Цвета виджета", "Widget colours")) {
            Toggle(t("Свои цвета текста", "Custom text colours"), isOn: widgetBinding.usesOwnColors)
                .font(.system(.body, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)

            if model.widgetTheme.usesOwnColors {
                colorRow(t("Текст", "Text"), hex: widgetBinding.inkHex)
                colorRow(t("Зачёркивание", "Strikethrough"), hex: widgetBinding.strikeHex)
            } else {
                Text(t("Сейчас виджет берёт цвета из вкладки «Экран».", "The widget currently uses the colours from the Screen tab."))
                    .font(.footnote)
                    .foregroundStyle(theme.inkColor.opacity(0.5))
            }
        }
    }

    private var widgetCheckboxCard: some View {
        card(t("Чекбоксы", "Checkboxes")) {
            Picker(t("Форма", "Shape"), selection: widgetBinding.checkboxStyle) {
                ForEach(WidgetCheckboxStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            slider(t("Размер кружка", "Checkbox size"), value: widgetBinding.checkboxScale, range: 0.7...1.8)
        }
    }

    private var widgetTextCard: some View {
        card(t("Текст и плотность", "Text and density")) {
            slider(t("Размер текста", "Text size"), value: widgetBinding.textScale, range: 0.8...1.4)
            slider(t("Расстояние между строками", "Line spacing"), value: widgetBinding.rowSpacing, range: 0.6...1.8)
        }
    }

    private var widgetContentCard: some View {
        card(t("Содержимое", "Contents")) {
            Toggle(t("Название тетрадки", "Notebook name"), isOn: widgetBinding.showNotebookName)
                .font(.system(.body, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
            Toggle(t("Показывать выполненные", "Show completed"), isOn: widgetBinding.showCompleted)
                .font(.system(.body, design: theme.fontStyle.design))
                .foregroundStyle(theme.inkColor)
            Text(t("На экране блокировки iOS всегда рисует виджеты одним системным цветом: фон и свои цвета видны только на домашнем экране.", "On the lock screen iOS always tints widgets a single system colour, so backgrounds and custom colours only show on the home screen."))
                .font(.footnote)
                .foregroundStyle(theme.inkColor.opacity(0.5))
        }
    }

    // MARK: - Shared

    /// Shown only when the App Group entitlement is missing: the app
    /// itself works, but widgets read a different store and stay empty.
    private var appGroupWarningCard: some View {
        card(t("Виджеты не увидят задачи", "Widgets can’t see your tasks")) {
            Text(t("Общий контейнер (App Group) недоступен в этой сборке, поэтому приложение и виджеты хранят данные раздельно. Само приложение работает нормально.", "The shared container (App Group) is unavailable in this build, so the app and its widgets keep separate data. The app itself works fine."))
                .font(.footnote)
                .foregroundStyle(theme.inkColor.opacity(0.6))
            Text(t("Как включить: в Xcode выберите таргеты Rovna и RovnaWidgets -> Signing & Capabilities -> «+ Capability» -> App Groups -> поставьте галочку на \(APP_GROUP_ID). Нужна учётная запись разработчика: на бесплатном Apple ID эта возможность недоступна.", "To enable it: in Xcode select the Rovna and RovnaWidgets targets -> Signing & Capabilities -> “+ Capability” -> App Groups -> tick \(APP_GROUP_ID). A paid developer account is required; a free Apple ID cannot use App Groups."))
                .font(.footnote)
                .foregroundStyle(theme.inkColor.opacity(0.45))
        }
        .overlay(alignment: .topTrailing) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15))
                .foregroundStyle(theme.strikeColor)
                .padding(14)
        }
    }

    private var lockScreenCard: some View {
        card(t("Кнопка на экране блокировки", "Lock screen button")) {
            Button {
                tutorial = .lockScreenModal
            } label: {
                Label(t("Как настроить кнопку", "How to set up the button"), systemImage: "lock.iphone")
                    .font(.system(.body, design: theme.fontStyle.design).weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
            }
            .surfaceCapsule(theme)

            Button {
                tutorial = .customIcon
            } label: {
                Label(t("Как сменить иконку кнопки", "How to change its icon"), systemImage: "paintpalette")
                    .font(.system(.body, design: theme.fontStyle.design).weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
            }
            .surfaceCapsule(theme)

            Text(t("Тетрадку выбирают внутри самой команды: в инструкции это шаг про поле «Тетрадка». Без выбора задача уходит в последнюю открытую.",
                   "The notebook is set inside the shortcut itself - see the step about the “Notebook” field in the guide. Without it, tasks go to the last opened notebook."))
                .font(.footnote)
                .foregroundStyle(theme.inkColor.opacity(0.5))
        }
    }

    private var resetCard: some View {
        Button {
            withAnimation(.snappy) {
                model.theme = .default
                model.widgetTheme = .default
            }
        } label: {
            Text(t("Сбросить оформление", "Reset appearance"))
                .font(.system(.body, design: theme.fontStyle.design))
                .foregroundStyle(theme.strikeColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
        .surfaceCard(theme, cornerRadius: 20)
    }
}
