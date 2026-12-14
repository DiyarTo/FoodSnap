import SwiftUI

/// App entry point.
@main
struct FoodSnapApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = RecipeStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(Theme.accent)
                .preferredColorScheme(.light)
        }
        // Save when the app goes to the background.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { store.save() }
        }
    }
}
