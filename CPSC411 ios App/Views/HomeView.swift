import SwiftUI

/// The launch screen: a tagline, the live recipe count, and the app's three main actions.
struct HomeView: View {
    @Environment(RecipeStore.self) private var store
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var isAddingRecipe = false

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                // Tighter spacing in landscape on iPhone so everything fits without scrolling.
                VStack(spacing: verticalSizeClass == .compact ? 20 : 40) {
                    VStack(spacing: 12) {
                        Text("Snap a dish, find the recipe.")
                        Text("Take a photo of any food and FoodSnap will match it to recipes in your cookbook so you can make it yourself.")
                            .foregroundStyle(.secondary)
                        Text(summary)
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)

                    VStack(spacing: 12) {
                        NavigationLink("Scan Food", value: Route.scanFood)
                        NavigationLink("Browse Recipes", value: Route.recipes)
                        Button("Add Recipe") { isAddingRecipe = true }
                    }
                    .buttonStyle(.box)
                }
                .frame(maxWidth: 500)
                .padding(Theme.margin)
                // Centered when it fits; scrolls instead of squashing when it doesn't (landscape, large text).
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationTitle("FoodSnap")
        .sheet(isPresented: $isAddingRecipe) {
            RecipeFormView(recipe: nil)
        }
    }

    private var summary: String {
        let count = store.recipes.count
        return count == 1 ? "You have 1 recipe in your cookbook." : "You have \(count) recipes in your cookbook."
    }
}
