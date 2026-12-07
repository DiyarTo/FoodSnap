import UIKit

enum RecipeCategory: String, CaseIterable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case dessert = "Dessert"

    /// Icon used for new recipes in this category until they get a photo.
    var symbolName: String {
        switch self {
        case .breakfast: "cup.and.saucer"
        case .lunch: "takeoutbag.and.cup.and.straw"
        case .dinner: "fork.knife"
        case .dessert: "birthday.cake"
        }
    }
}

struct Recipe: Identifiable, Equatable {
    var id = UUID()
    var name: String
    var category: RecipeCategory
    var cookTimeMinutes: Int
    var servings: Int
    var isVegetarian: Bool
    var ingredients: [String]
    var steps: [String]

    /// Extra words used to match a scanned photo to this recipe (e.g. "pizza", "flatbread").
    /// The words in the recipe's name are matched too.
    var keywords: [String]

    var symbolName: String
    var photoData: Data? = nil
    var thumbnailData: Data? = nil

    var photo: UIImage? { photoData.flatMap(UIImage.init(data:)) }
    var photoThumbnail: UIImage? { thumbnailData.flatMap(UIImage.init(data:)) }
    var symbolImage: UIImage? { UIImage(systemName: symbolName) }

    var summaryText: String {
        "\(category.rawValue) • \(cookTimeMinutes) min • Serves \(servings)"
    }

    /// Stores a photo (pass nil to remove it) plus a small square thumbnail for list rows.
    mutating func setPhoto(_ image: UIImage?) {
        photoData = image?.jpegData(compressionQuality: 0.85)
        thumbnailData = image?.squareThumbnail(side: 44).jpegData(compressionQuality: 0.8)
    }

    /// Starting values for a brand-new recipe.
    static func blank(category: RecipeCategory = .dinner) -> Recipe {
        Recipe(name: "", category: category, cookTimeMinutes: 30, servings: 2, isVegetarian: false,
               ingredients: [], steps: [], keywords: [], symbolName: category.symbolName)
    }
}

extension Recipe {
    /// One item per line, without blank lines or any "1." / "2)" / "•" / "-" the user typed in front.
    static func lines(from text: String) -> [String] {
        text.split(whereSeparator: \.isNewline)
            .map { line in
                line.trimmingCharacters(in: .whitespaces)
                    .replacingOccurrences(of: #"^(\d+[.)]|[•*-])\s*"#, with: "", options: .regularExpression)
            }
            .filter { !$0.isEmpty }
    }

    /// Comma- or newline-separated keywords, lowercased, with blanks and duplicates removed.
    static func keywords(from text: String) -> [String] {
        var seen = Set<String>()
        return text.split(whereSeparator: { $0 == "," || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}

extension Recipe {
    static let samples: [Recipe] = [
        Recipe(name: "Margherita Pizza",
               category: .dinner, cookTimeMinutes: 35, servings: 4, isVegetarian: true,
               ingredients: ["1 lb pizza dough", "1/2 cup tomato sauce", "8 oz fresh mozzarella",
                             "Fresh basil leaves", "2 tbsp olive oil", "Salt"],
               steps: ["Preheat the oven to 475°F.",
                       "Stretch the dough into a 12-inch round.",
                       "Spread sauce, then add torn mozzarella.",
                       "Bake 12–15 minutes until the crust is golden.",
                       "Top with basil and a drizzle of olive oil."],
               keywords: ["pizza", "flatbread"],
               symbolName: "flame"),

        Recipe(name: "Spaghetti Bolognese",
               category: .dinner, cookTimeMinutes: 50, servings: 4, isVegetarian: false,
               ingredients: ["12 oz spaghetti", "1 lb ground beef", "1 onion, diced",
                             "2 garlic cloves", "1 can crushed tomatoes", "Parmesan"],
               steps: ["Brown the beef with onion and garlic.",
                       "Add tomatoes and simmer 30 minutes.",
                       "Cook spaghetti in salted water until al dente.",
                       "Toss pasta with sauce and top with parmesan."],
               keywords: ["pasta", "spaghetti", "noodle", "noodles"],
               symbolName: "fork.knife"),

        Recipe(name: "Caesar Salad",
               category: .lunch, cookTimeMinutes: 15, servings: 2, isVegetarian: true,
               ingredients: ["1 head romaine lettuce", "1 cup croutons", "1/3 cup Caesar dressing",
                             "1/4 cup shaved parmesan", "Lemon wedge"],
               steps: ["Wash and chop the romaine.",
                       "Toss with dressing.",
                       "Top with croutons, parmesan and a squeeze of lemon."],
               keywords: ["salad", "lettuce", "greens", "vegetable"],
               symbolName: "leaf"),

        Recipe(name: "Fluffy Pancakes",
               category: .breakfast, cookTimeMinutes: 20, servings: 3, isVegetarian: true,
               ingredients: ["1 1/2 cups flour", "1 tbsp sugar", "2 tsp baking powder",
                             "1 1/4 cups milk", "1 egg", "3 tbsp melted butter"],
               steps: ["Whisk the dry ingredients together.",
                       "Whisk milk, egg and butter, then fold into the dry mix.",
                       "Cook 1/4 cup portions on a hot griddle until bubbles form.",
                       "Flip and cook until golden."],
               keywords: ["pancake", "crepe", "waffle", "griddle cake"],
               symbolName: "cup.and.saucer"),

        Recipe(name: "Chicken Tacos",
               category: .dinner, cookTimeMinutes: 25, servings: 4, isVegetarian: false,
               ingredients: ["1 lb chicken thighs", "8 small tortillas", "1 tbsp taco seasoning",
                             "1 avocado", "Salsa", "Lime"],
               steps: ["Season and grill the chicken, then slice.",
                       "Warm the tortillas.",
                       "Fill with chicken, avocado and salsa.",
                       "Finish with a squeeze of lime."],
               keywords: ["taco", "burrito", "tortilla", "quesadilla"],
               symbolName: "takeoutbag.and.cup.and.straw"),

        Recipe(name: "Classic Cheeseburger",
               category: .lunch, cookTimeMinutes: 20, servings: 4, isVegetarian: false,
               ingredients: ["1 lb ground beef", "4 burger buns", "4 cheddar slices",
                             "Lettuce", "Tomato", "Pickles"],
               steps: ["Form 4 patties and season with salt and pepper.",
                       "Grill 3–4 minutes per side; add cheese at the end.",
                       "Toast the buns.",
                       "Assemble with lettuce, tomato and pickles."],
               keywords: ["hamburger", "burger", "cheeseburger", "sandwich"],
               symbolName: "fork.knife.circle"),

        Recipe(name: "Tomato Basil Soup",
               category: .lunch, cookTimeMinutes: 40, servings: 4, isVegetarian: true,
               ingredients: ["2 cans whole tomatoes", "1 onion", "3 garlic cloves",
                             "2 cups vegetable broth", "1/2 cup cream", "Fresh basil"],
               steps: ["Sauté onion and garlic until soft.",
                       "Add tomatoes and broth; simmer 20 minutes.",
                       "Blend until smooth and stir in cream.",
                       "Garnish with basil."],
               keywords: ["soup", "stew", "bisque", "tomato"],
               symbolName: "carrot"),

        Recipe(name: "Chocolate Chip Cookies",
               category: .dessert, cookTimeMinutes: 30, servings: 24, isVegetarian: true,
               ingredients: ["2 1/4 cups flour", "1 cup butter", "3/4 cup brown sugar",
                             "1/2 cup sugar", "2 eggs", "2 cups chocolate chips"],
               steps: ["Cream butter and sugars.",
                       "Beat in eggs, then mix in flour.",
                       "Fold in chocolate chips.",
                       "Bake at 375°F for 9–11 minutes."],
               keywords: ["cookie", "cookies", "biscuit", "baked goods"],
               symbolName: "birthday.cake")
    ]
}
