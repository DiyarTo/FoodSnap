import SwiftUI

/// One recipe: photo or icon, category, name, stat tiles, ingredients and steps.
/// It looks the recipe up by ID, so it always shows the saved version, and goes back if it's deleted.
struct RecipeDetailView: View {
    let recipeID: UUID
    @Environment(RecipeStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editingRecipe: Recipe?

    private var recipe: Recipe? { store.recipe(withID: recipeID) }

    var body: some View {
        ScrollView {
            if let recipe {
                content(for: recipe)
            }
        }
        .navigationTitle(recipe?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .toolbar {
            Button("Edit") { editingRecipe = recipe }
        }
        .sheet(item: $editingRecipe) { recipe in
            RecipeFormView(recipe: recipe)
        }
        .onChange(of: recipe == nil) { _, isDeleted in
            if isDeleted { dismiss() }
        }
    }

    private func content(for recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            RecipeImage(photo: recipe.photo, symbolName: recipe.symbolName)
                .aspectRatio(1 / 0.65, contentMode: .fit)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.category.rawValue.uppercased())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(recipe.name)
                    .font(.title2)
            }

            HStack(spacing: 8) {
                statTile(value: "\(recipe.cookTimeMinutes) min", caption: "Cook time")
                statTile(value: "\(recipe.servings)", caption: "Servings")
                statTile(value: recipe.isVegetarian ? "Yes" : "No", caption: "Vegetarian")
            }
            .padding(.bottom, 8)

            Text("Ingredients")
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { _, ingredient in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•")
                        Text(ingredient)
                    }
                }
            }
            .padding(.bottom, 8)

            Text("Steps")
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(index + 1).")
                            .monospacedDigit()
                        Text(step)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.margin)
    }

    private func statTile(value: String, caption: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
        .background(Theme.box)
        .accessibilityElement(children: .combine)
    }
}
