import Foundation

final class RecipeStore {
    static let shared = RecipeStore()

    let recipes: [Recipe] = Recipe.samples

    private init() {}

    func recipe(withID id: UUID) -> Recipe? {
        recipes.first { $0.id == id }
    }
}
