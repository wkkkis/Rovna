import SwiftUI

@main
struct RovnaApp: App {
    @StateObject private var model = TasksViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .onOpenURL { url in
                    // rovna://add - deep link into quick add,
                    // used by widget taps on empty space.
                    if url.host == "add" || url.path.contains("add") {
                        model.quickAddPresented = true
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    // The lock screen control (in app mode) leaves a
                    // flag instead of drawing UI; picking it up here
                    // shows the quick-add sheet on activation.
                    if phase == .active {
                        model.handleActivation()
                    } else {
                        // Appearance writes are debounced; make sure a
                        // change made just before backgrounding lands.
                        model.flushAppearance()
                    }
                }
                // `.receive(on:)` is load-bearing, not tidiness:
                // NotificationCenter delivers synchronously on whichever
                // thread posted, and the poster is an AppIntent's
                // `perform()`, which runs off-main. Touching this
                // @MainActor model from there trips Swift's queue
                // assertion and crashes the app
                // (_dispatch_assert_queue_fail).
                .onReceive(NotificationCenter.default
                    .publisher(for: .quickAddRequested)
                    .receive(on: DispatchQueue.main)) { _ in
                    // Same control, but the app was already running, so
                    // no activation follows the intent.
                    model.quickAddPresented = true
                }
        }
    }
}
