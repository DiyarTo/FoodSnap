import Foundation

/// Something recognized in a photo, e.g. "pizza" with 0.93 confidence.
struct FoodLabel: Equatable {
    let name: String
    let confidence: Float
}

/// A recipe that matches a scanned photo.
struct RecipeMatch {
    let recipe: Recipe
    let confidence: Float
    /// The photo label that matched, e.g. "spaghetti".
    let matchedLabel: String
}

/// Matches photo labels against each recipe's keywords and the words in its name.
enum RecipeMatcher {
    /// Labels less confident than this are ignored. Vision's scores run low (a clear pizza can score ~6%),
    /// and the match percentage is shown to the user, so this only filters out noise.
    static let minimumConfidence: Float = 0.05

    /// Labels too vague to describe a dish ("food") or to name a recipe after.
    static let genericLabels: Set<String> = ["food", "dish", "meal", "cuisine", "produce", "ingredient"]

    /// Recipes that match any of the labels, best match first.
    static func matches(for labels: [FoodLabel], in recipes: [Recipe]) -> [RecipeMatch] {
        let usableLabels = labels.filter { $0.confidence >= minimumConfidence }
        let scored = recipes.compactMap { recipe -> (match: RecipeMatch, inName: Bool)? in
            let nameTerms = terms(from: recipe.name.split(whereSeparator: { !$0.isLetter }).map(String.init))
            let allTerms = nameTerms.union(terms(from: recipe.keywords))
            let matching = usableLabels.filter { labelMatches($0.name, terms: allTerms) }
            // Highest confidence wins; on a tie, prefer a label that's in the recipe's name.
            guard let best = matching.max(by: { a, b in
                a.confidence != b.confidence
                    ? a.confidence < b.confidence
                    : !labelMatches(a.name, terms: nameTerms) && labelMatches(b.name, terms: nameTerms)
            }) else { return nil }
            return (RecipeMatch(recipe: recipe, confidence: best.confidence, matchedLabel: best.name),
                    labelMatches(best.name, terms: nameTerms))
        }
        // Vision often gives a dish and its broader category the same score ("pancake" and "baked goods"),
        // so on a tie, the recipe whose name contains the label comes first.
        return scored
            .sorted { a, b in
                a.match.confidence != b.match.confidence ? a.match.confidence > b.match.confidence : a.inName && !b.inName
            }
            .map(\.match)
    }

    /// Labels for a dish name the user typed in place of photo recognition: the whole phrase, plus each
    /// word scored slightly lower, so "chicken tacos" ranks Chicken Tacos above other chicken recipes.
    static func labels(forTyped text: String) -> [FoodLabel] {
        let phrase = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !phrase.isEmpty else { return [] }
        var seen: Set<String> = [phrase]
        let words = phrase.split(whereSeparator: { !$0.isLetter }).map(String.init)
            .filter { $0.count >= 3 && seen.insert($0).inserted }
        return [FoodLabel(name: phrase, confidence: 1)] + words.map { FoodLabel(name: $0, confidence: 0.9) }
    }

    /// The most confident specific labels, e.g. to describe the photo or suggest a name for a new recipe.
    static func topLabels(_ labels: [FoodLabel], limit: Int = 3) -> [FoodLabel] {
        Array(labels
            .filter { $0.confidence >= minimumConfidence && !genericLabels.contains($0.name) }
            .sorted { $0.confidence > $1.confidence }
            .prefix(limit))
    }

    /// Normalized words to match labels against, skipping short and purely descriptive words.
    static func terms(from words: [String]) -> Set<String> {
        Set(words
            .map { normalize($0) }
            .filter { $0.count >= 3 && !ignoredNameWords.contains($0) })
    }

    /// True if the label equals a term, or its last word does ("tomato soup" matches "soup").
    static func labelMatches(_ label: String, terms: Set<String>) -> Bool {
        let normalized = normalize(label)
        if terms.contains(normalized) { return true }
        if let lastWord = normalized.split(separator: " ").last, terms.contains(String(lastWord)) { return true }
        return false
    }

    /// Lowercase, "baked_goods" → "baked good", and plural "s" dropped so "tacos" matches "taco".
    static func normalize(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { word in
                word.count > 3 && word.hasSuffix("s") && !word.hasSuffix("ss") ? String(word.dropLast()) : String(word)
            }
            .joined(separator: " ")
    }

    /// Describing words in recipe names that shouldn't count as matches on their own.
    private static let ignoredNameWords: Set<String> = ["classic", "fluffy", "fresh", "homemade", "easy", "with", "and", "the"]
}
