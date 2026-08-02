import SwiftUI
import WidgetKit

// Personalisation model, shared with the widgets so the notebook looks
// like the same object everywhere. Stored as JSON in the App Group.

let THEME_STORAGE_KEY = "notebook_theme_v1"

enum NotebookPaperStyle: String, Codable, CaseIterable, Identifiable {
    case ruled
    case grid
    case plain

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .ruled: return t("Линейка", "Ruled")
        case .grid:  return t("Клетка", "Grid")
        case .plain: return t("Гладкая", "Plain")
        }
    }
}

enum NotebookFontStyle: String, Codable, CaseIterable, Identifiable {
    case rounded
    case serif
    case mono
    case system

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .rounded: return t("Круглый", "Rounded")
        case .serif:   return t("С засечками", "Serif")
        case .mono:    return t("Моно", "Mono")
        case .system:  return t("Системный", "System")
        }
    }

    var design: Font.Design {
        switch self {
        case .rounded: return .rounded
        case .serif:   return .serif
        case .mono:    return .monospaced
        case .system:  return .default
        }
    }
}

/// A named paper-and-ink pairing shown as one tap in settings.
struct NotebookPreset: Identifiable {
    let id: String
    let name: String
    let paperHex: String
    let inkHex: String
    let strikeHex: String

    static let all: [NotebookPreset] = [
        NotebookPreset(id: "minimal", name: t("Минимал", "Minimal"), paperHex: "0B0B0C", inkHex: "F2F2F4", strikeHex: "D0605A"),
        NotebookPreset(id: "classic", name: t("Классика", "Classic"), paperHex: "FDFAEF", inkHex: "29335C", strikeHex: "9E3D38"),
        NotebookPreset(id: "snow", name: t("Снег", "Snow"), paperHex: "FFFFFF", inkHex: "1C1C1E", strikeHex: "C0392B"),
        NotebookPreset(id: "night", name: t("Ночь", "Night"), paperHex: "211F1E", inkHex: "D1D9F2", strikeHex: "E07A5F"),
        NotebookPreset(id: "kraft", name: t("Крафт", "Kraft"), paperHex: "EFE3C8", inkHex: "4A3B2A", strikeHex: "A34730"),
        NotebookPreset(id: "mint", name: t("Мята", "Mint"), paperHex: "E9F5EE", inkHex: "1F3D33", strikeHex: "B34A4A"),
    ]
}

struct NotebookThemeSettings: Codable, Equatable {
    // Defaults follow the app's reference design: near-black minimal
    // surfaces, plain paper. Classic (ruled cream notebook) is one
    // preset tap away.
    var fontStyle: NotebookFontStyle = .rounded
    var textScale: Double = 1.0            // 0.85 … 1.3
    var paperStyle: NotebookPaperStyle = .plain
    var paperHex: String = "0B0B0C"
    var inkHex: String = "F2F2F4"
    var strikeHex: String = "D0605A"

    static let `default` = NotebookThemeSettings()

    var paperColor: Color { Color(hex: paperHex) ?? Color(hex: "FDFAEF")! }
    var inkColor: Color { Color(hex: inkHex) ?? Color(hex: "29335C")! }
    var strikeColor: Color { Color(hex: strikeHex) ?? Color(hex: "9E3D38")! }

    /// Rule lines derive from ink so every palette stays coherent
    /// without asking the user for another colour.
    var ruleColor: Color { inkColor.opacity(0.16) }

    var paperIsDark: Bool { (Color(hex: paperHex)?.perceivedBrightness ?? 1) < 0.5 }

    /// Card fill on top of the paper - the rounded-rect surfaces the
    /// minimal design is built from. Derived from paper brightness so
    /// every palette keeps contrast without extra knobs.
    var surfaceColor: Color {
        paperIsDark ? Color.white.opacity(0.07) : Color.black.opacity(0.05)
    }

    var surfaceSecondaryColor: Color {
        paperIsDark ? Color.white.opacity(0.11) : Color.black.opacity(0.08)
    }

    /// The bright standout element (the FAB): ink-colored disk with
    /// paper-colored glyph, like the reference's white circle on black.
    var fabColor: Color { inkColor }
    var fabGlyphColor: Color { paperColor }

    /// Tint for system controls - switches, sliders, swipe actions.
    ///
    /// Deliberately not `inkColor`. UIKit draws these controls with white
    /// knobs and white labels *on top of* the tint, so a near-white ink
    /// (every dark palette) produced a white switch with an invisible
    /// knob and a Delete button whose title vanished into its own
    /// background. The strike colour is saturated in every preset, so
    /// white always reads on it.
    var accentColor: Color { strikeColor }

    func entryFont(base: CGFloat = 19) -> Font {
        .system(size: base * textScale, design: fontStyle.design)
    }

    mutating func apply(_ preset: NotebookPreset) {
        paperHex = preset.paperHex
        inkHex = preset.inkHex
        strikeHex = preset.strikeHex
    }
}

// MARK: - Widget appearance

let WIDGET_THEME_STORAGE_KEY = "widget_theme_v1"

enum WidgetCheckboxStyle: String, Codable, CaseIterable, Identifiable {
    case circle
    case square
    case dot
    case none

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .circle: return t("Кружок", "Circle")
        case .square: return t("Квадрат", "Square")
        case .dot:    return t("Точка", "Dot")
        case .none:   return t("Без", "None")
        }
    }

    /// SF Symbol for the widget row, per state.
    func symbol(crossedOut: Bool) -> String? {
        switch self {
        case .circle: return crossedOut ? "checkmark.circle.fill" : "circle"
        case .square: return crossedOut ? "checkmark.square.fill" : "square"
        case .dot:    return crossedOut ? "checkmark" : "circle.fill"
        case .none:   return nil
        }
    }
}

enum WidgetBackgroundStyle: String, Codable, CaseIterable, Identifiable {
    /// The same paper the app draws.
    case app
    /// A solid colour picked just for the widget.
    case custom
    /// No fill - the home screen wallpaper shows through.
    case clear

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .app:    return t("Как в приложении", "Match app")
        case .custom: return t("Свой цвет", "Custom")
        case .clear:  return t("Прозрачный", "Clear")
        }
    }
}

/// Widget-only appearance, kept separate from the app's theme so the
/// home screen can be tuned (own background, bigger checkboxes, smaller
/// text) without touching how the app itself looks.
struct WidgetThemeSettings: Codable, Equatable {
    var checkboxStyle: WidgetCheckboxStyle = .circle
    var checkboxScale: Double = 1.0     // 0.7 … 1.8
    var textScale: Double = 1.0         // 0.8 … 1.4
    var rowSpacing: Double = 1.0        // 0.6 … 1.8
    var showNotebookName: Bool = true
    var showCompleted: Bool = true

    var backgroundStyle: WidgetBackgroundStyle = .app
    var backgroundHex: String = "16161A"
    /// When false the widget keeps the app's ink/strike colours.
    var usesOwnColors: Bool = false
    var inkHex: String = "F2F2F4"
    var strikeHex: String = "D0605A"

    static let `default` = WidgetThemeSettings()

    var checkboxSize: CGFloat { 14 * checkboxScale }
    func textSize(base: CGFloat) -> CGFloat { base * textScale }

    var backgroundColor: Color { Color(hex: backgroundHex) ?? .black }
    var ownInkColor: Color { Color(hex: inkHex) ?? .white }
    var ownStrikeColor: Color { Color(hex: strikeHex) ?? .red }

    /// Ink actually used, given the "own colours" switch.
    func ink(appTheme: NotebookThemeSettings) -> Color {
        usesOwnColors ? ownInkColor : appTheme.inkColor
    }

    func strike(appTheme: NotebookThemeSettings) -> Color {
        usesOwnColors ? ownStrikeColor : appTheme.strikeColor
    }
}

struct ThemeStore {
    static var shared: ThemeStore { ThemeStore() }

    private let storage: SharedStorage

    init(storage: SharedStorage = .shared) {
        self.storage = storage
    }

    func load() -> NotebookThemeSettings {
        guard let data = storage.data(forKey: THEME_STORAGE_KEY),
              let decoded = try? JSONDecoder().decode(NotebookThemeSettings.self, from: data) else {
            return .default
        }
        return decoded
    }

    func save(_ theme: NotebookThemeSettings) {
        if let data = try? JSONEncoder().encode(theme) {
            storage.set(data, forKey: THEME_STORAGE_KEY)
        }
        // Widgets draw with the same theme; repaint them on every change.
        reloadTaskWidgets()
    }

    func loadWidget() -> WidgetThemeSettings {
        guard let data = storage.data(forKey: WIDGET_THEME_STORAGE_KEY),
              let decoded = try? JSONDecoder().decode(WidgetThemeSettings.self, from: data) else {
            return .default
        }
        return decoded
    }

    func saveWidget(_ settings: WidgetThemeSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            storage.set(data, forKey: WIDGET_THEME_STORAGE_KEY)
        }
        reloadTaskWidgets()
    }
}

// MARK: - Hex colors

extension Color {
    init?(hex: String) {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let rgb = UInt64(value, radix: 16) else { return nil }
        self.init(red: Double((rgb >> 16) & 0xFF) / 255,
                  green: Double((rgb >> 8) & 0xFF) / 255,
                  blue: Double(rgb & 0xFF) / 255)
    }

    var hexString: String {
        let ui = UIColor(self)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(format: "%02X%02X%02X",
                      Int(round(red * 255)), Int(round(green * 255)), Int(round(blue * 255)))
    }

    var perceivedBrightness: Double {
        let ui = UIColor(self)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return 0.299 * red + 0.587 * green + 0.114 * blue
    }
}

// MARK: - Paper

/// Themed notebook page background: ruled, grid, or plain. Shared by
/// the app and the home screen widgets.
struct ThemedNotebookPaper: View {
    var theme: NotebookThemeSettings
    var lineSpacing: CGFloat = 38

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                theme.paperColor
                if theme.paperStyle != .plain {
                    Path { path in
                        var y = lineSpacing
                        while y < proxy.size.height {
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                            y += lineSpacing
                        }
                        if theme.paperStyle == .grid {
                            var x = lineSpacing
                            while x < proxy.size.width {
                                path.move(to: CGPoint(x: x, y: 0))
                                path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                                x += lineSpacing
                            }
                        }
                    }
                    .stroke(theme.ruleColor, lineWidth: 1)
                }
            }
        }
        .ignoresSafeArea()
    }
}
