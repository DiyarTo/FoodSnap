import SwiftUI

/// What Matches shows: the scanned photo plus either Vision's labels or a dish name the user typed.
struct MatchRequest: Hashable, Identifiable {
    let id = UUID()
    let photo: UIImage
    let labels: [FoodLabel]
    /// Set when the user typed the dish name because the photo couldn't be recognized.
    let typedDishName: String?

    /// Matches for what Vision recognized in the photo.
    init(photo: UIImage, labels: [FoodLabel]) {
        self.photo = photo
        self.labels = labels
        self.typedDishName = nil
    }

    /// Matches for a dish name the user typed instead.
    init(photo: UIImage, typedDishName: String) {
        self.photo = photo
        self.labels = RecipeMatcher.labels(forTyped: typedDishName)
        self.typedDishName = typedDishName
    }

    static func == (lhs: MatchRequest, rhs: MatchRequest) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// Recipes that match a scanned photo, best match first, with an option to save the photo as a new recipe.
struct MatchResultsView: View {
    let request: MatchRequest
    @Environment(RecipeStore.self) private var store
    @State private var newRecipeDraft: Recipe?

    /// Recomputed whenever recipes change, so a recipe saved from here appears straight away.
    private var matches: [RecipeMatch] {
        RecipeMatcher.matches(for: request.labels, in: store.recipes)
    }

    var body: some View {
        List {
            Section {
                ForEach(matches, id: \.recipe.id) { match in
                    NavigationLink(value: Route.recipeDetail(match.recipe.id)) {
                        RecipeRow(recipe: match.recipe, detail: detail(for: match))
                    }
                    .listRowBackground(Theme.box)
                }
            } header: {
                // The photo and button live in the section's header and footer, which (unlike rows)
                // aren't clipped to the list's rounded corners.
                VStack(alignment: .leading, spacing: 12) {
                    RecipeImage(photo: request.photo, symbolName: "photo")
                        .frame(height: 200)
                        .accessibilityHidden(true)
                    // A fixed colour: `.secondary` would dim again on top of the header's own dimming.
                    Text(description)
                        .foregroundStyle(Color(uiColor: .secondaryLabel))
                    Text("Matching Recipes")
                        .font(.subheadline)
                        .foregroundStyle(Color(uiColor: .secondaryLabel))
                        .padding(.top, 12)
                }
                .font(.body)  // headers default to a smaller font
                .textCase(nil)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            } footer: {
                VStack(alignment: .leading, spacing: 20) {
                    if matches.isEmpty {
                        Text(noMatchesText)
                    }
                    Button("Add as New Recipe", action: addAsNewRecipe)
                        .buttonStyle(.box)
                        .font(.body)  // footers default to a smaller font
                }
                .padding(.top, 8)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0))
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.white)
        .navigationTitle("Matches")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .sheet(item: $newRecipeDraft) { draft in
            RecipeFormView(recipe: nil, prefill: draft)
        }
    }

    private var description: String {
        if let name = request.typedDishName {
            return "Recipes matching “\(name)”"
        }
        let top = RecipeMatcher.topLabels(request.labels)
        guard !top.isEmpty else { return "FoodSnap couldn't recognize any food in this photo." }
        return "Looks like: " + top.map { "\($0.name) (\(Self.percent($0.confidence)))" }.joined(separator: ", ")
    }

    private var noMatchesText: String {
        request.typedDishName.map { "No recipes in your cookbook match “\($0)”." }
            ?? "No recipes in your cookbook match this photo."
    }

    /// Percentages only mean something for photo recognition, not for a typed name.
    private func detail(for match: RecipeMatch) -> String {
        request.typedDishName == nil
            ? "\(Self.percent(match.confidence)) match • \(match.recipe.summaryText)"
            : match.recipe.summaryText
    }

    /// Opens the new-recipe form with this photo, and a name and keywords taken from what was recognized or typed.
    private func addAsNewRecipe() {
        let suggestions = request.typedDishName.map { [$0.lowercased()] }
            ?? RecipeMatcher.topLabels(request.labels).map(\.name)
        var draft = Recipe.blank()
        draft.setPhoto(request.photo)
        draft.name = suggestions.first?.capitalized ?? ""
        draft.keywords = suggestions
        newRecipeDraft = draft
    }

    private static func percent(_ confidence: Float) -> String {
        "\(Int((confidence * 100).rounded()))%"
    }
}
