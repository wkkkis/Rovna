import SwiftUI

/// One widget line, shared by the widget itself and the settings
/// preview. They used to be two hand-kept copies of the same layout,
/// which is exactly how the preview ended up advertising a strikethrough
/// the real widget never drew.
struct WidgetTaskRow: View {
    let task: DictationTask
    let theme: NotebookThemeSettings
    let widgetTheme: WidgetThemeSettings
    /// Lock screen widgets are flattened to one system tint by iOS, so
    /// custom colours only apply on the home screen.
    var isAccessory = false

    private var usesThemeColors: Bool { !isAccessory }
    private var ink: Color { widgetTheme.ink(appTheme: theme) }
    private var strike: Color { widgetTheme.strike(appTheme: theme) }

    var body: some View {
        HStack(alignment: .center, spacing: isAccessory ? 5 : 7) {
            if let symbol = widgetTheme.checkboxStyle.symbol(crossedOut: task.isCrossedOut) {
                Image(systemName: symbol)
                    .font(.system(size: widgetTheme.checkboxSize * (isAccessory ? 0.85 : 1),
                                  weight: .light))
                    .foregroundStyle(checkboxStyle)
                    .frame(width: widgetTheme.checkboxSize * (isAccessory ? 0.95 : 1.15))
            }

            Text(task.title)
                .font(.system(size: widgetTheme.textSize(base: isAccessory ? 13 : 14),
                              weight: .regular,
                              design: theme.fontStyle.design))
                .foregroundStyle(textStyle)
                .lineLimit(1)
                // Drawn by hand rather than with `.strikethrough`: that
                // modifier is a text attribute, and the vibrancy pass iOS
                // runs over lock screen widgets drops it - the task went
                // grey with no line through it.
                .overlay {
                    if task.isCrossedOut {
                        Capsule()
                            .fill(strikeStyle)
                            .frame(height: isAccessory ? 1.2 : 1.4)
                    }
                }

            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }

    private var checkboxStyle: AnyShapeStyle {
        guard usesThemeColors else {
            return AnyShapeStyle(.primary.opacity(task.isCrossedOut ? 0.55 : 0.75))
        }
        return AnyShapeStyle(task.isCrossedOut ? strike : ink.opacity(0.4))
    }

    private var textStyle: AnyShapeStyle {
        guard usesThemeColors else {
            return AnyShapeStyle(.primary.opacity(task.isCrossedOut ? 0.45 : 1))
        }
        return AnyShapeStyle(ink.opacity(task.isCrossedOut ? 0.45 : 1))
    }

    /// Kept close to full strength: at 45% over a wallpaper the line was
    /// the first thing to disappear.
    private var strikeStyle: AnyShapeStyle {
        usesThemeColors ? AnyShapeStyle(strike) : AnyShapeStyle(.primary.opacity(0.85))
    }
}
