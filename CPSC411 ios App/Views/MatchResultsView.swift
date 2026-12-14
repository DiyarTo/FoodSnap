import SwiftUI

/// A photo with its labels or a typed dish name.
struct MatchRequest: Hashable, Identifiable {
    let id = UUID()
    let photo: UIImage
    let labels: [FoodLabel]
    let typedDishName: String?

    init(photo: UIImage, labels: [FoodLabel]) {
        self.photo = photo
        self.labels = labels
        self.typedDishName = nil
    }

    init(photo: UIImage, typedDishName: String) {
        self.photo = photo
        self.labels = RecipeMatcher.labels(forTyped: typedDishName)
        self.typedDishName = typedDishName
    }

    static func == (lhs: MatchRequest, rhs: MatchRequest) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// Recipes matching a photo, best first.
struct MatchResultsView: View {
    let request: MatchRequest
    @Environment(RecipeStore.self) private var store
    @State private var newRecipeDraft: Recipe?

    /// Recomputed when recipes change.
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
                VStack(alignment: .leading, spacing: 12) {
                    RecipeImage(photo: request.photo, symbolName: "photo")
                        .frame(height: 200)
                        .accessibilityHidden(true)
                    Text(description)
                        .foregroundStyle(Color(uiColor: .secondaryLabel))
                    Text("Matching Recipes")
                        .font(.subheadline)
                        .foregroundStyle(Color(uiColor: .secondaryLabel))
                        .padding(.top, 12)
                }
                .font(.body)
                .textCase(nil)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            } footer: {
                VStack(alignment: .leading, spacing: 20) {
                    if matches.isEmpty {
                        Text(noMatchesText)
                    }
                    Button("Add as New Recipe", action: addAsNewRecipe)
                        .buttonStyle(.box)
                        .font(.body)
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

    private func detail(for match: RecipeMatch) -> String {
        request.typedDishName == nil
            ? "\(Self.percent(match.confidence)) match • \(match.recipe.summaryText)"
            : match.recipe.summaryText
    }

    /// Opens a new recipe pre-filled from the photo.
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
