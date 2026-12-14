import CoreData
import Foundation
import Observation

/// The cookbook, saved with Core Data.
@Observable
final class RecipeStore {
    static let shared = RecipeStore(container: makeContainer())

    /// All recipes, oldest first.
    private(set) var recipes: [Recipe] = []

    private let container: NSPersistentContainer
    private var context: NSManagedObjectContext { container.viewContext }

    init(container: NSPersistentContainer) {
        self.container = container
        seedSamplesIfNeeded()
        reload()
    }

    /// A recipe by ID, or nil if deleted.
    func recipe(withID id: UUID) -> Recipe? {
        recipes.first { $0.id == id }
    }

    /// Saves a new recipe.
    func add(_ recipe: Recipe) {
        let entity = RecipeEntity(context: context)
        entity.createdAt = Date()
        apply(recipe, to: entity)
        saveAndReload()
    }

    /// Saves changes to a recipe.
    func update(_ recipe: Recipe) {
        guard let entity = entity(withID: recipe.id) else { return }
        apply(recipe, to: entity)
        saveAndReload()
    }

    /// Deletes a recipe.
    func delete(id: UUID) {
        guard let entity = entity(withID: id) else { return }
        context.delete(entity)
        saveAndReload()
    }

    /// Writes pending changes to disk.
    func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            print("Failed to save recipes: \(error)")
            context.rollback()
        }
    }

    /// The Core Data model, loaded once.
    static let model: NSManagedObjectModel = {
        guard let url = Bundle(for: RecipeEntity.self).url(forResource: "CPSC411_ios_App", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            fatalError("Core Data model CPSC411_ios_App.momd is missing from the app bundle")
        }
        return model
    }()

    /// Opens the store; in memory for tests.
    static func makeContainer(inMemory: Bool = false) -> NSPersistentContainer {
        let container = NSPersistentContainer(name: "CPSC411_ios_App", managedObjectModel: model)
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error { print("Failed to load recipe store: \(error)") }
        }

        // Recreate the store if it can't be opened.
        if container.persistentStoreCoordinator.persistentStores.isEmpty,
           let url = container.persistentStoreDescriptions.first?.url {
            try? container.persistentStoreCoordinator.destroyPersistentStore(at: url, type: .sqlite)
            container.loadPersistentStores { _, error in
                if let error { fatalError("Unable to load recipe store: \(error)") }
            }
        }
        return container
    }

    private static let didSeedSamplesKey = "FoodSnapDidSeedSamples"

    /// Adds the samples to a new store, once.
    private func seedSamplesIfNeeded() {
        let coordinator = container.persistentStoreCoordinator
        guard let store = coordinator.persistentStores.first else { return }
        var metadata = coordinator.metadata(for: store)
        guard metadata[Self.didSeedSamplesKey] as? Bool != true else { return }

        for (index, sample) in Recipe.samples.enumerated() {
            let entity = RecipeEntity(context: context)
            entity.createdAt = Date(timeIntervalSince1970: TimeInterval(index))
            apply(sample, to: entity)
        }
        metadata[Self.didSeedSamplesKey] = true
        coordinator.setMetadata(metadata, for: store)
        save()
    }

    private func saveAndReload() {
        save()
        reload()
    }

    /// Reloads `recipes` from Core Data.
    private func reload() {
        let request = NSFetchRequest<RecipeEntity>(entityName: "RecipeEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        do {
            recipes = try context.fetch(request).map(makeRecipe)
        } catch {
            print("Failed to load recipes: \(error)")
            recipes = []
        }
    }

    private func entity(withID id: UUID) -> RecipeEntity? {
        let request = NSFetchRequest<RecipeEntity>(entityName: "RecipeEntity")
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        return try? context.fetch(request).first
    }

    /// Entity to Recipe.
    private func makeRecipe(from entity: RecipeEntity) -> Recipe {
        Recipe(id: entity.id,
               name: entity.name,
               category: RecipeCategory(rawValue: entity.category) ?? .dinner,
               cookTimeMinutes: Int(entity.cookTimeMinutes),
               servings: Int(entity.servings),
               isVegetarian: entity.isVegetarian,
               ingredients: Self.splitLines(entity.ingredients),
               steps: Self.splitLines(entity.steps),
               keywords: Self.splitLines(entity.keywords),
               symbolName: entity.symbolName,
               photoData: entity.photoData,
               thumbnailData: entity.thumbnailData)
    }

    /// Recipe to entity.
    private func apply(_ recipe: Recipe, to entity: RecipeEntity) {
        entity.id = recipe.id
        entity.name = recipe.name
        entity.category = recipe.category.rawValue
        entity.cookTimeMinutes = Int64(recipe.cookTimeMinutes)
        entity.servings = Int64(recipe.servings)
        entity.isVegetarian = recipe.isVegetarian
        entity.ingredients = recipe.ingredients.joined(separator: "\n")
        entity.steps = recipe.steps.joined(separator: "\n")
        entity.keywords = recipe.keywords.joined(separator: "\n")
        entity.symbolName = recipe.symbolName
        entity.photoData = recipe.photoData
        entity.thumbnailData = recipe.thumbnailData
    }

    private static func splitLines(_ text: String) -> [String] {
        text.split(separator: "\n").map(String.init)
    }
}
