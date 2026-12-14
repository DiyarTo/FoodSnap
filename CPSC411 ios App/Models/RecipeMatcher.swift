import Foundation

/// A label and its confidence (0 to 1).
struct FoodLabel: Equatable {
    let name: String
    let confidence: Float
}

/// A recipe that matched a label.
struct RecipeMatch {
    let recipe: Recipe
    let confidence: Float
    let matchedLabel: String
}

/// Matches labels to recipes.
enum RecipeMatcher {
    /// Labels below this are ignored.
    static let minimumConfidence: Float = 0.05

    /// Labels too vague to use.
    static let genericLabels: Set<String> = ["food", "dish", "meal", "cuisine", "produce", "ingredient"]

    /// Matching recipes, best first.
    static func matches(for labels: [FoodLabel], in recipes: [Recipe]) -> [RecipeMatch] {
        let usableLabels = labels.filter { $0.confidence >= minimumConfidence }
        let scored = recipes.compactMap { recipe -> (match: RecipeMatch, inName: Bool)? in
            let nameTerms = terms(from: recipe.name.split(whereSeparator: { !$0.isLetter }).map(String.init))
            let allTerms = nameTerms.union(terms(from: recipe.keywords))
            let matching = usableLabels.filter { labelMatches($0.name, terms: allTerms) }
            // Highest confidence; ties go to labels in the name.
            guard let best = matching.max(by: { a, b in
                a.confidence != b.confidence
                    ? a.confidence < b.confidence
                    : !labelMatches(a.name, terms: nameTerms) && labelMatches(b.name, terms: nameTerms)
            }) else { return nil }
            return (RecipeMatch(recipe: recipe, confidence: best.confidence, matchedLabel: best.name),
                    labelMatches(best.name, terms: nameTerms))
        }
        return scored
            .sorted { a, b in
                a.match.confidence != b.match.confidence ? a.match.confidence > b.match.confidence : a.inName && !b.inName
            }
            .map(\.match)
    }

    /// Labels for a typed dish name.
    static func labels(forTyped text: String) -> [FoodLabel] {
        let phrase = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !phrase.isEmpty else { return [] }
        var seen: Set<String> = [phrase]
        let words = phrase.split(whereSeparator: { !$0.isLetter }).map(String.init)
            .filter { $0.count >= 3 && seen.insert($0).inserted }
        return [FoodLabel(name: phrase, confidence: 1)] + words.map { FoodLabel(name: $0, confidence: 0.9) }
    }

    /// Most confident non-generic labels.
    static func topLabels(_ labels: [FoodLabel], limit: Int = 3) -> [FoodLabel] {
        Array(labels
            .filter { $0.confidence >= minimumConfidence && !genericLabels.contains($0.name) }
            .sorted { $0.confidence > $1.confidence }
            .prefix(limit))
    }

    /// Normalized words to match against.
    static func terms(from words: [String]) -> Set<String> {
        Set(words
            .map { normalize($0) }
            .filter { $0.count >= 3 && !ignoredNameWords.contains($0) })
    }

    /// True if the label or its last word is a term.
    static func labelMatches(_ label: String, terms: Set<String>) -> Bool {
        let normalized = normalize(label)
        if terms.contains(normalized) { return true }
        if let lastWord = normalized.split(separator: " ").last, terms.contains(String(lastWord)) { return true }
        return false
    }

    /// Lowercase, without a plural "s".
    static func normalize(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { word in
                word.count > 3 && word.hasSuffix("s") && !word.hasSuffix("ss") ? String(word.dropLast()) : String(word)
            }
            .joined(separator: " ")
    }

    /// Descriptive words that don't count.
    private static let ignoredNameWords: Set<String> = ["classic", "fluffy", "fresh", "homemade", "easy", "with", "and", "the"]
}
