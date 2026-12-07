import SwiftUI

/// Every recipe in the cookbook, oldest first. Swipe a row left to delete it.
struct RecipeListView: View {
    @Environment(RecipeStore.self) private var store
    @State private var isAddingRecipe = false

    var body: some View {
        List {
            ForEach(store.recipes) { recipe in
                NavigationLink(value: Route.recipeDetail(recipe.id)) {
                    RecipeRow(recipe: recipe)
                }
                .listRowBackground(Theme.box)
                .swipeActions {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        store.delete(id: recipe.id)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.white)
        .overlay {
            if store.recipes.isEmpty {
                ContentUnavailableView("No Recipes Yet", systemImage: "book.closed",
                                       description: Text("Tap + to add one."))
            }
        }
        .navigationTitle("Recipes")
        .toolbarRole(.editor)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add Recipe", systemImage: "plus") { isAddingRecipe = true }
            }
        }
        .sheet(isPresented: $isAddingRecipe) {
            RecipeFormView(recipe: nil)
        }
    }
}
