# Rovna

A notebook for tasks on iPhone. Write a line, cross it out when it's
done - the way a paper shopping list works.

Everything stays on the device: no account, no network, no analytics.
The interface uses the system Liquid Glass material on iOS 26 and falls
back to soft, solid surfaces below it. English and Russian, following
the phone's language.

## Features

- **Notebooks.** Separate lists (Home, Work, ...) with their own tasks.
- **Grouped by day.** Today, Yesterday, Last 7 days, then dates, with
  the time each line was written.
- **Swipe to delete**, tap to cross out with a hand-drawn pen stroke.
- **Widgets.** One notebook per widget, on the Home Screen or the Lock
  Screen. Tapping a line crosses it out in place, without unlocking.
- **Add from the Lock Screen** through a Shortcuts action, so the app
  never has to open.
- **Appearance.** Font, text size, ruled/grid/plain paper, six colour
  presets or your own colours - separately for the app and the widget.

Requires iOS 18. Liquid Glass and Lock Screen controls need iOS 26.

## Building

The Xcode project is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate
open Rovna.xcodeproj
```

To run on a device, pick your team under Signing & Capabilities for both
the `Rovna` and `RovnaWidgets` targets.

A quick check without opening Xcode:

```bash
xcodebuild -project Rovna.xcodeproj -scheme Rovna \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Adding a task from the Lock Screen

iOS does not let third-party apps draw over the Lock Screen. The one
sanctioned way to type there is the system Shortcut control, which the
Shortcuts app is allowed to render on top of it:

1. Open Shortcuts and create a shortcut with the **Add task** action
   from Rovna. Leave the **Text** field empty - that empty field is what
   makes iOS ask "What to write?".
2. Press and hold the Lock Screen -> **Customize** -> **Lock Screen**.
   Remove the flashlight, tap the free slot, choose **Shortcut** and
   pick the one you made.
3. Press and hold the button: a text field appears on the Lock Screen
   and the app stays closed.

The same shortcut works from the Action Button and from Siri. Setting a
custom icon and a target notebook is done on the shortcut itself; the
app walks through all of it under Settings -> Lock screen button.

## Widgets

Add a widget from the Home Screen (long-press an empty spot -> `+`) or
under the clock on the Lock Screen (**Customize**).

Each widget shows one notebook: long-press it -> **Edit Widget** ->
**Notebook**. Place two side by side and Home and Work are visible at a
glance. Tapping a line crosses it out immediately, including on the Lock
Screen, where the intent is allowed to run without unlocking.

Widget appearance - checkbox shape and size, text size, row spacing,
background and colours - lives in Settings -> Widget, with a live
preview that renders with the widget's own code.

## Layout

- `Sources/Shared/` - task model, storage, App Intents and the widget
  row. Compiled into both targets; the intents in particular have to be
  in both, because an intent with `openAppWhenRun` is continued in the
  app's process.
- `Sources/App/` - the app: lists, task screens, settings, tutorials.
- `Sources/Widgets/` - the WidgetKit extension and the Lock Screen
  control.
- `Config/` - Info.plists and entitlements.
- `Resources/` - assets, the string catalogue and the privacy manifest.

Data lives in an App Group so the widgets can read it. When that
entitlement is unavailable the app falls back to its own storage and
says so in Settings - it keeps working, the widgets just stay empty.

## Releasing

See [RELEASE.md](RELEASE.md) for the App Store checklist.

## Licence

MIT - see [LICENSE](LICENSE).
