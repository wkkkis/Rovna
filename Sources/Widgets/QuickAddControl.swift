import SwiftUI
import WidgetKit

// The app's own lock screen control (iOS 18+), living in the same slot
// as the flashlight and camera. Add it from Settings → Wallpaper →
// Customize, or from the Control Center gallery. Pressing it opens the
// app straight into the quick-add sheet.
//
// For typing without the app opening at all, use the system Shortcut
// control pointed at `AddTaskIntent`: Shortcuts draws its own
// input dialog over the lock screen. That path asks for no permissions,
// which is why the notification-based variant was dropped.

struct QuickAddAppControl: ControlWidget {
    static let kind = "com.wkkkis.rovna.quickadd.app"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: OpenQuickAddIntent()) {
                Label(t("Записать задачу", "Add task"), systemImage: "square.and.pencil")
            }
        }
        .displayName(tr("Записать задачу", "Add task"))
        .description(tr("Откроет приложение сразу в окно добавления задачи",
                        "Opens the app straight into the add-task sheet"))
    }
}
