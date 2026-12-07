import SwiftUI

/// Form for creating a recipe or editing an existing one, shown as a sheet. Save writes to `RecipeStore`.
struct RecipeFormView: View {
    @Environment(RecipeStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let existingRecipe: Recipe?
    /// The recipe as the form opened, for the icon rule.
    private let original: Recipe

    /// Name, category, cook time, servings, vegetarian and photo are edited on this copy directly.
    @State private var draft: Recipe
    @State private var keywordsText: String
    @State private var ingredientsText: String
    @State private var stepsText: String
    /// Decoded once, so typing doesn't re-decode the photo on every keystroke.
    @State private var photoPreview: UIImage?

    @State private var isShowingLibrary = false
    @State private var isShowingCamera = false
    @State private var isConfirmingDelete = false
    @State private var isDeleteConfirmed = false

    /// - Parameters:
    ///   - recipe: The recipe to edit, or nil to create a new one.
    ///   - prefill: Starting values for a new recipe, e.g. a scanned photo and suggested name.
    init(recipe: Recipe?, prefill: Recipe? = nil) {
        let start = recipe ?? prefill ?? .blank()
        existingRecipe = recipe
        original = start
        _draft = State(initialValue: start)
        _keywordsText = State(initialValue: start.keywords.joined(separator: ", "))
        _ingredientsText = State(initialValue: start.ingredients.joined(separator: "\n"))
        _stepsText = State(initialValue: start.steps.joined(separator: "\n"))
        _photoPreview = State(initialValue: start.photo)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    photoSection
                    fields
                    if existingRecipe != nil {
                        Button("Delete Recipe", role: .destructive) { isConfirmingDelete = true }
                            .buttonStyle(.box)
                            .padding(.top, 12)
                    }
                }
                .padding(Theme.margin)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.white)
            .navigationTitle(existingRecipe == nil ? "New Recipe" : "Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(trimmedName.isEmpty)
                }
            }
            .alert("Delete “\(original.name)”?", isPresented: $isConfirmingDelete) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    isDeleteConfirmed = true
                    dismiss()
                }
            } message: {
                Text("This can't be undone.")
            }
        }
        // Swiping the sheet down won't throw away typing; Cancel and Save are the ways out.
        .interactiveDismissDisabled()
        .photoSource(showLibrary: $isShowingLibrary, showCamera: $isShowingCamera) { image in
            draft.setPhoto(image)
            photoPreview = image
        }
        .onDisappear {
            // Delete only once the sheet has closed, so the detail screen underneath can go back cleanly.
            if isDeleteConfirmed, let id = existingRecipe?.id {
                store.delete(id: id)
            }
        }
    }

    // MARK: - Sections

    private var photoSection: some View {
        VStack(spacing: 8) {
            RecipeImage(photo: photoPreview, symbolName: iconName(for: draft.category))
                .aspectRatio(1 / 0.65, contentMode: .fit)
                .accessibilityHidden(true)

            Menu {
                if PhotoSource.isCameraAvailable {
                    Button("Take Photo", systemImage: "camera") { isShowingCamera = true }
                }
                Button("Choose from Library", systemImage: "photo.on.rectangle") { isShowingLibrary = true }
                if photoPreview != nil {
                    Button("Remove Photo", systemImage: "trash", role: .destructive) {
                        draft.setPhoto(nil)
                        photoPreview = nil
                    }
                }
            } label: {
                Text(photoPreview == nil ? "Add Photo" : "Change Photo")
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: 22)
                    .padding(.vertical, 9)
                    .background(Theme.box)
            }
        }
    }

    @ViewBuilder private var fields: some View {
        CaptionedField(caption: "Name") {
            TextField("Recipe name", text: $draft.name)
                .textInputAutocapitalization(.words)
                .accessibilityLabel("Name")
                .boxed(padding: 10)
        }

        CaptionedField(caption: "Category") {
            Picker("Category", selection: $draft.category) {
                ForEach(RecipeCategory.allCases, id: \.self) { category in
                    Text(category.rawValue).tag(category)
                }
            }
            .pickerStyle(.segmented)
        }

        CaptionedField(caption: "Cook time") {
            Stepper(value: $draft.cookTimeMinutes, in: 0...600, step: 5) {
                Text("\(draft.cookTimeMinutes) min")
            }
            .accessibilityLabel("Cook time")
            .boxed(padding: 8)
        }

        CaptionedField(caption: "Servings") {
            Stepper(value: $draft.servings, in: 1...100) {
                Text("Serves \(draft.servings)")
            }
            .accessibilityLabel("Servings")
            .boxed(padding: 8)
        }

        Toggle("Vegetarian", isOn: $draft.isVegetarian)
            .tint(.green)  // the standard switch colour, instead of the app's dark-gray accent
            .boxed(padding: 8)

        CaptionedField(caption: "Keywords for photo matching (comma-separated)") {
            TextField("e.g. pizza, flatbread", text: $keywordsText)
                .textInputAutocapitalization(.never)
                .accessibilityLabel("Keywords")
                .boxed(padding: 10)
        }

        CaptionedField(caption: "Ingredients (one per line)") {
            TextField("", text: $ingredientsText, axis: .vertical)
                .lineLimit(5...)
                .accessibilityLabel("Ingredients")
                .boxed(padding: 8)
        }

        CaptionedField(caption: "Steps (one per line)") {
            TextField("", text: $stepsText, axis: .vertical)
                .lineLimit(5...)
                .accessibilityLabel("Steps")
                .boxed(padding: 8)
        }
    }

    // MARK: - Logic

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// New recipes use their category's icon. Existing ones keep a custom icon, but follow the category
    /// if they were using the old category's icon.
    private func iconName(for category: RecipeCategory) -> String {
        if existingRecipe == nil || original.symbolName == original.category.symbolName {
            return category.symbolName
        }
        return original.symbolName
    }

    private func save() {
        var recipe = draft
        recipe.name = trimmedName
        recipe.symbolName = iconName(for: draft.category)
        recipe.keywords = Recipe.keywords(from: keywordsText)
        recipe.ingredients = Recipe.lines(from: ingredientsText)
        recipe.steps = Recipe.lines(from: stepsText)

        if existingRecipe == nil {
            store.add(recipe)
        } else {
            store.update(recipe)
        }
        dismiss()
    }
}
