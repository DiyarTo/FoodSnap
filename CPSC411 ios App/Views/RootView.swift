import Observation
import SwiftUI

/// Screens on the navigation stack.
enum Route: Hashable {
    case scanFood
    case recipes
    case recipeDetail(UUID)
    case matches(MatchRequest)
}

/// Holds the navigation path.
@Observable
final class Navigator {
    var path: [Route] = []
}

/// Navigation stack, rooted at Home.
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
