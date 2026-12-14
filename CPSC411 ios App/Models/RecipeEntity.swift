import CoreData

/// Core Data object for one recipe.
@objc(RecipeEntity)
nonisolated final class RecipeEntity: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var category: String
    @NSManaged var cookTimeMinutes: Int64
    @NSManaged var servings: Int64
    @NSManaged var isVegetarian: Bool
    @NSManaged var ingredients: String
    @NSManaged var steps: String
    @NSManaged var keywords: String
    @NSManaged var symbolName: String
    @NSManaged var photoData: Data?
    @NSManaged var thumbnailData: Data?
    @NSManaged var createdAt: Date
}
