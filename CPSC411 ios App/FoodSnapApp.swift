import SwiftUI

/// App entry point. Replaces the UIKit AppDelegate + SceneDelegate.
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
        .onChange(of: scenePhase) { _, phase in
            // Write any pending changes when the app goes to the background.
            if phase == .background { store.save() }
        }
    }
}
