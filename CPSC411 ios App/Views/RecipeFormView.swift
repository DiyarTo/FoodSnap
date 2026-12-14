import SwiftUI

/// Add or edit a recipe.
struct RecipeFormView: View {
    @Environment(RecipeStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let existingRecipe: Recipe?
    private let original: Recipe

    @State private var draft: Recipe
    @State private var keywordsText: String
    @State private var ingredientsText: String
    @State private var stepsText: String
    @State private var photoPreview: UIImage?

    @State private var isShowingLibrary = false
    @State private var isShowingCamera = false
    @State private var isConfirmingDelete = false
    @State private var isDeleteConfirmed = false

    /// Pass nil to create a recipe.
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
        // Don't lose typing to a swipe.
        .interactiveDismissDisabled()
        .photoSource(showLibrary: $isShowingLibrary, showCamera: $isShowingCamera) { image in
            draft.setPhoto(image)
            photoPreview = image
        }
        // Delete after the sheet closes.
        .onDisappear {
            if isDeleteConfirmed, let id = existingRecipe?.id {
                store.delete(id: id)
            }
        }
    }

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
            .tint(.green)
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

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Category icon, unless the recipe has its own.
    private func iconName(for category: RecipeCategory) -> String {
        if existingRecipe == nil || original.symbolName == original.category.symbolName {
            return category.symbolName
        }
        return original.symbolName
    }

    /// Saves the form to the store.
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
