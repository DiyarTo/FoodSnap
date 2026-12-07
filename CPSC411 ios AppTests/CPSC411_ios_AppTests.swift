import CoreData
import Testing
import UIKit
@testable import CPSC411_ios_App

@MainActor
struct RecipeMatcherTests {
    let recipes = Recipe.samples

    private func names(for labels: [FoodLabel]) -> [String] {
        RecipeMatcher.matches(for: labels, in: recipes).map(\.recipe.name)
    }

    @Test func pizzaPhotoMatchesMargherita() {
        let matches = RecipeMatcher.matches(for: [FoodLabel(name: "pizza", confidence: 0.9)], in: recipes)
        #expect(matches.map(\.recipe.name) == ["Margherita Pizza"])
        #expect(matches.first?.confidence == 0.9)
        #expect(matches.first?.matchedLabel == "pizza")
    }

    @Test func pluralAndMultiWordLabelsMatch() {
        #expect(names(for: [FoodLabel(name: "baked goods", confidence: 0.6),
                            FoodLabel(name: "tacos", confidence: 0.4)]) == ["Chocolate Chip Cookies", "Chicken Tacos"])
        // Falls back to the last word: "tomato soup" → "soup".
        #expect(names(for: [FoodLabel(name: "tomato soup", confidence: 0.7)]) == ["Tomato Basil Soup"])
    }

    @Test func bestMatchComesFirst() {
        #expect(names(for: [FoodLabel(name: "pizza", confidence: 0.3),
                            FoodLabel(name: "spaghetti", confidence: 0.8)]) == ["Spaghetti Bolognese", "Margherita Pizza"])
    }

    @Test func tiesGoToTheRecipeNamedAfterTheLabel() {
        // Vision scored a pancake photo "baked goods 0.44" and "pancake 0.44"; cookies have the "baked goods" keyword.
        #expect(names(for: [FoodLabel(name: "baked goods", confidence: 0.44),
                            FoodLabel(name: "pancake", confidence: 0.44)]) == ["Fluffy Pancakes", "Chocolate Chip Cookies"])
    }

    @Test func lowConfidenceAndUnrelatedLabelsAreIgnored() {
        #expect(names(for: [FoodLabel(name: "pizza", confidence: 0.02),
                            FoodLabel(name: "car", confidence: 0.9)]).isEmpty)
    }

    @Test func userRecipesMatchOnNameAndKeywords() {
        var omelette = Recipe.blank(category: .breakfast)
        omelette.name = "Veggie Omelette"
        omelette.keywords = ["eggs"]
        let matches = RecipeMatcher.matches(for: [FoodLabel(name: "egg", confidence: 0.7)], in: [omelette])
        #expect(matches.map(\.recipe.name) == ["Veggie Omelette"])
        let byName = RecipeMatcher.matches(for: [FoodLabel(name: "omelette", confidence: 0.5)], in: [omelette])
        #expect(byName.count == 1)
    }

    @Test func typedNameBecomesPhraseAndWordLabels() {
        #expect(RecipeMatcher.labels(forTyped: "  Chicken Tacos ")
                == [FoodLabel(name: "chicken tacos", confidence: 1),
                    FoodLabel(name: "chicken", confidence: 0.9),
                    FoodLabel(name: "tacos", confidence: 0.9)])
        #expect(RecipeMatcher.labels(forTyped: "pizza") == [FoodLabel(name: "pizza", confidence: 1)])
        #expect(RecipeMatcher.labels(forTyped: "   ").isEmpty)
    }

    @Test func typedNamesFindRecipes() {
        #expect(names(for: RecipeMatcher.labels(forTyped: "pancakes")) == ["Fluffy Pancakes"])
        #expect(names(for: RecipeMatcher.labels(forTyped: "pasta")) == ["Spaghetti Bolognese"])
        #expect(names(for: RecipeMatcher.labels(forTyped: "Pizza slice")) == ["Margherita Pizza"])
        #expect(names(for: RecipeMatcher.labels(forTyped: "sushi")).isEmpty)

        // The full phrase outranks a single shared word.
        var chickenSoup = Recipe.blank()
        chickenSoup.name = "Chicken Noodle Soup"
        let matches = RecipeMatcher.matches(for: RecipeMatcher.labels(forTyped: "chicken tacos"),
                                            in: recipes + [chickenSoup])
        #expect(matches.map(\.recipe.name) == ["Chicken Tacos", "Chicken Noodle Soup"])
    }

    @Test func topLabelsSkipGenericOnes() {
        let labels = [FoodLabel(name: "food", confidence: 0.95), FoodLabel(name: "pizza", confidence: 0.9),
                      FoodLabel(name: "cheese", confidence: 0.4), FoodLabel(name: "plate", confidence: 0.03)]
        #expect(RecipeMatcher.topLabels(labels).map(\.name) == ["pizza", "cheese"])
    }
}

@MainActor
struct RecipeTextParsingTests {
    @Test func linesDropBlanksAndTypedNumbering() {
        #expect(Recipe.lines(from: "1. Preheat oven\n\n2) Mix it\n• Bake\n- Serve  \n10. Enjoy")
                == ["Preheat oven", "Mix it", "Bake", "Serve", "Enjoy"])
    }

    @Test func keywordsAreLowercasedAndDeduplicated() {
        #expect(Recipe.keywords(from: "Pizza, flatbread,\npizza, ") == ["pizza", "flatbread"])
    }
}

@MainActor
struct RecipeStoreTests {
    private func makeStore() -> (RecipeStore, NSPersistentContainer) {
        let container = RecipeStore.makeContainer(inMemory: true)
        return (RecipeStore(container: container), container)
    }

    private func samplePhoto() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 20))
        }
    }

    @Test func seedsSampleRecipesOnlyOnce() {
        let (store, container) = makeStore()
        #expect(store.recipes.map(\.name) == Recipe.samples.map(\.name))

        store.delete(id: store.recipes[0].id)
        let reopened = RecipeStore(container: container)
        #expect(reopened.recipes.count == Recipe.samples.count - 1)
    }

    @Test func addUpdateAndDelete() throws {
        let (store, container) = makeStore()
        var recipe = Recipe.blank(category: .breakfast)
        recipe.name = "Veggie Omelette"
        recipe.ingredients = ["2 eggs", "Spinach"]
        recipe.steps = ["Whisk the eggs.", "Cook with spinach."]
        recipe.keywords = ["omelette", "egg"]

        store.add(recipe)
        #expect(store.recipes.last == recipe)

        recipe.cookTimeMinutes = 10
        recipe.isVegetarian = true
        recipe.setPhoto(samplePhoto())
        store.update(recipe)
        let reopened = RecipeStore(container: container)
        #expect(reopened.recipe(withID: recipe.id) == recipe)
        #expect(reopened.recipe(withID: recipe.id)?.photo != nil)
        // Square and at least 44px; reloaded from JPEG at scale 1, so it's 44pt × the screen scale in pixels.
        let thumbnail = try #require(reopened.recipe(withID: recipe.id)?.photoThumbnail)
        #expect(thumbnail.size.width == thumbnail.size.height && thumbnail.size.width >= 44)

        store.delete(id: recipe.id)
        #expect(store.recipe(withID: recipe.id) == nil)
        #expect(RecipeStore(container: container).recipe(withID: recipe.id) == nil)
    }

    @Test func removingAPhotoClearsBothImages() {
        var recipe = Recipe.blank()
        recipe.setPhoto(samplePhoto())
        #expect(recipe.photoData != nil && recipe.thumbnailData != nil)
        recipe.setPhoto(nil)
        #expect(recipe.photoData == nil && recipe.thumbnailData == nil)
    }
}
