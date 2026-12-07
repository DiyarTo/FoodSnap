import CoreData
import Foundation

extension Notification.Name {
    /// Posted by `RecipeStore` after recipes are added, changed or deleted.
    static let recipesDidChange = Notification.Name("RecipeStore.recipesDidChange")
}

/// The cookbook. Recipes are saved with Core Data so they survive relaunches.
/// Screens read `recipes` and listen for `.recipesDidChange` to refresh.
final class RecipeStore {
    static let shared = RecipeStore(container: makeContainer())

    /// All recipes, oldest first (the built-in samples, then the user's own).
    private(set) var recipes: [Recipe] = []

    private let container: NSPersistentContainer
    private var context: NSManagedObjectContext { container.viewContext }

    init(container: NSPersistentContainer) {
        self.container = container
        seedSamplesIfNeeded()
        reload()
    }

    func recipe(withID id: UUID) -> Recipe? {
        recipes.first { $0.id == id }
    }

    func add(_ recipe: Recipe) {
        let entity = RecipeEntity(context: context)
        entity.createdAt = Date()
        apply(recipe, to: entity)
        saveAndNotify()
    }

    func update(_ recipe: Recipe) {
        guard let entity = entity(withID: recipe.id) else { return }
        apply(recipe, to: entity)
        saveAndNotify()
    }

    func delete(id: UUID) {
        guard let entity = entity(withID: id) else { return }
        context.delete(entity)
        saveAndNotify()
    }

    /// Writes any pending changes to disk.
    func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            print("Failed to save recipes: \(error)")
            context.rollback()
        }
    }

    // MARK: - Core Data setup

    /// Loaded once and shared, so every container (including in-memory ones in tests) uses the same model.
    static let model: NSManagedObjectModel = {
        guard let url = Bundle(for: RecipeEntity.self).url(forResource: "CPSC411_ios_App", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            fatalError("Core Data model CPSC411_ios_App.momd is missing from the app bundle")
        }
        return model
    }()

    static func makeContainer(inMemory: Bool = false) -> NSPersistentContainer {
        let container = NSPersistentContainer(name: "CPSC411_ios_App", managedObjectModel: model)
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error { print("Failed to load recipe store: \(error)") }
        }

        // A store left by an older development build may not match the current model. Start fresh instead of crashing.
        if container.persistentStoreCoordinator.persistentStores.isEmpty,
           let url = container.persistentStoreDescriptions.first?.url {
            try? container.persistentStoreCoordinator.destroyPersistentStore(at: url, type: .sqlite)
            container.loadPersistentStores { _, error in
                if let error { fatalError("Unable to load recipe store: \(error)") }
            }
        }
        return container
    }

    // MARK: - Private

    private static let didSeedSamplesKey = "FoodSnapDidSeedSamples"

    /// Adds the sample recipes the first time a store is created. The flag lives in the store's own metadata,
    /// so deleting every recipe doesn't bring the samples back.
    private func seedSamplesIfNeeded() {
        let coordinator = container.persistentStoreCoordinator
        guard let store = coordinator.persistentStores.first else { return }
        var metadata = coordinator.metadata(for: store)
        guard metadata[Self.didSeedSamplesKey] as? Bool != true else { return }

        for (index, sample) in Recipe.samples.enumerated() {
            let entity = RecipeEntity(context: context)
            // Dates at the start of 1970 keep the samples in order, ahead of anything the user adds.
            entity.createdAt = Date(timeIntervalSince1970: TimeInterval(index))
            apply(sample, to: entity)
        }
        metadata[Self.didSeedSamplesKey] = true
        coordinator.setMetadata(metadata, for: store)
        save()
    }

    private func saveAndNotify() {
        save()
        reload()
        NotificationCenter.default.post(name: .recipesDidChange, object: self)
    }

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
