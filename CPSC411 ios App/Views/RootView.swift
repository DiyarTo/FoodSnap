import Observation
import SwiftUI

/// Every screen you can push onto the navigation stack.
enum Route: Hashable {
    case scanFood
    case recipes
    case recipeDetail(UUID)
    case matches(MatchRequest)
}

/// Owns the navigation path, so a screen can push in code (Scan Food opens Matches once recognition finishes).
/// Screens read it from the environment.
@Observable
final class Navigator {
    var path: [Route] = []
}

/// The navigation stack that every screen lives in, with Home at its root.
struct RootView: View {
    @State private var navigator = Navigator()

    var body: some View {
        NavigationStack(path: $navigator.path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .scanFood: ScanFoodView()
                    case .recipes: RecipeListView()
                    case .recipeDetail(let id): RecipeDetailView(recipeID: id)
                    case .matches(let request): MatchResultsView(request: request)
                    }
                }
        }
        .environment(navigator)
    }
}
