# Shipping Rovna to the App Store

Step by step, from nothing to "Waiting for Review". Sections 1-3 are
done once; 4-8 repeat for every release.

---

## Already handled in the project

Listed so you know it exists, not as work to do:

- Version `1.0.0`, build `1`.
- `PrivacyInfo.xcprivacy` in both the app and the extension. **Uploads
  are rejected automatically without it.** It declares: nothing
  collected, no tracking, and `UserDefaults` as the only reason-required
  API, with reason `CA92.1`.
- `ITSAppUsesNonExemptEncryption = false`, so App Store Connect stops
  asking about export compliance on every upload.
- Category Productivity, localisations en + ru.
- 1024x1024 icon with no alpha channel (alpha is a rejection reason).
- Release build verified against a real device; about 1 MB.

---

## 1. Register the identifiers (developer.apple.com)

1. Certificates, Identifiers & Profiles -> **Identifiers** -> `+` ->
   App IDs -> App. Create **two**: one for the app, one for the
   extension. The extension's ID must start with the app's:
   `com.wkkkis.rovna` and `com.wkkkis.rovna.widgets`.
2. Same page -> **App Groups** -> `+` -> create `group.com.wkkkis.rovna`.
3. Back in both App IDs -> tick **App Groups** -> select that group ->
   Save.

App Groups need a paid account. With one in place the widgets can read
the app's tasks and the warning in Settings disappears on its own.

## 2. Create the app record (App Store Connect)

1. [appstoreconnect.apple.com](https://appstoreconnect.apple.com) ->
   **My Apps** -> `+` -> **New App**.
2. iOS, name `Rovna`, the bundle ID from step 1, and any unique SKU
   (`rovna-ios` will do).

The name has to be free across the whole App Store - check by searching
before you commit to it.

## 3. Signing in Xcode

Open `Rovna.xcodeproj`. For both **Rovna** and **RovnaWidgets**:
Signing & Capabilities -> Team = your team, and confirm App Groups has
the right group ticked.

---

## 4. Archive

1. Choose **Any iOS Device (arm64)** at the top. Archive is disabled
   while a simulator is selected.
2. Product -> **Archive**.

## 5. Validate and upload

1. Organizer opens by itself (or Window -> Organizer).
2. **Validate App** -> Next through to the end. This catches almost
   everything: missing icons, wrong entitlements, duplicate bundle IDs.
3. **Distribute App** -> App Store Connect -> Upload.
4. The build shows up in App Store Connect after 5-15 minutes. If email
   reports a problem, fix it and upload again with a higher
   `CURRENT_PROJECT_VERSION` in `project.yml` - every upload needs a
   unique build number.

## 6. Fill in the listing

Until this is complete, "Submit for Review" stays greyed out.

**Screenshots.** One size is mandatory: iPhone 6.9" (1320 x 2868).
Ready-made ones are in [AppStore/](AppStore/).

**Description and keywords.** Comma-separated, no spaces needed:
`tasks, todo, checklist, widget, notebook, lock screen, shopping list`.

**Privacy policy URL - mandatory.** GitHub Pages is the quickest host:
repository Settings -> Pages -> Deploy from branch -> main.

**App Privacy** (left sidebar) -> Get Started -> **No, we do not collect
data**. That is accurate: no network, no analytics, everything on device.

**Age rating** -> answer no to everything -> 4+.

## 7. Notes for Review

The reviewer will not find the main feature on their own. Paste this:

> The app works fully offline: no account, no network, no data
> collection. Everything is stored on device.
>
> To try it: tap the round "+" button to add a task; tap a line to cross
> it out; Settings -> Widget tab to customise the widget appearance.
>
> The Lock Screen entry point is a Shortcuts action ("Add task"). The
> user adds it as a "Shortcut" control on the Lock Screen; in the app,
> Settings -> "Lock screen button" -> "Show me the steps" explains this.
> Widgets require the App Group entitlement, which is configured.

## 8. Submit

**Add for Review** -> **Submit to App Review**. Review usually takes
anywhere from a few hours to two days.

---

## If it gets rejected

The likely grounds for this particular app:

- **Guideline 4.2, Minimum Functionality** - "too simple". Answer: the
  value is in the widgets and Lock Screen entry, and attach a screenshot
  of the widget on the Home Screen.
- **Guideline 2.1, App Completeness** - the reviewer could not find the
  feature. Answer: the Notes above, in more detail.
- **Missing privacy manifest** - should not happen, the file ships in
  both targets, but if you see it, check `Resources/PrivacyInfo.xcprivacy`
  is a member of both.

Replies go through App Store Connect -> Resolution Center.

## Updates after the first release

1. Raise `MARKETING_VERSION` (say `1.0.1`) and
   `CURRENT_PROJECT_VERSION` in `project.yml`, then `xcodegen generate`.
2. Archive -> Validate -> Distribute.
3. In App Store Connect create a new version, write "What's New", pick
   the build, submit.

## Known limits, worth being honest about

- No sync between devices; everything is local.
- Widgets only see tasks once the App Group works (step 1).
- Typing on the Lock Screen is done by Shortcuts: iOS does not let
  third-party apps draw their own windows over it.
