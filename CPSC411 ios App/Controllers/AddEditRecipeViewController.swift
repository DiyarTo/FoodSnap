import UIKit

/// Form for creating a recipe or editing an existing one. Save writes to `RecipeStore`.
final class AddEditRecipeViewController: UIViewController {
    private let existingRecipe: Recipe?
    /// Holds the photo and anything the form doesn't edit directly (id, icon) until Save.
    private var draft: Recipe

    private lazy var photoPicker = PhotoPicker(presenter: self)
    private let photoView = Theme.recipeImageView()
    private let photoButton = Theme.secondaryButton("Add Photo")
    private let nameField = UITextField()
    private let categoryControl = UISegmentedControl(items: RecipeCategory.allCases.map(\.rawValue))
    private let cookTimeLabel = Theme.bodyLabel()
    private let cookTimeStepper = UIStepper()
    private let servingsLabel = Theme.bodyLabel()
    private let servingsStepper = UIStepper()
    private let vegetarianSwitch = UISwitch()
    private let keywordsField = UITextField()
    private let ingredientsView = UITextView()
    private let stepsView = UITextView()
    private var saveItem: UIBarButtonItem!

    /// - Parameters:
    ///   - recipe: The recipe to edit, or nil to create a new one.
    ///   - prefill: Starting values for a new recipe, e.g. a scanned photo and suggested name.
    init(recipe: Recipe?, prefill: Recipe? = nil) {
        existingRecipe = recipe
        draft = recipe ?? prefill ?? .blank()
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = existingRecipe == nil ? "New Recipe" : "Edit Recipe"
        view.backgroundColor = .white
        // Swiping the sheet down won't throw away typing; Cancel and Save are the ways out.
        isModalInPresentation = true

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        saveItem = UIBarButtonItem(
            systemItem: .save, primaryAction: UIAction { [weak self] _ in self?.save() })
        navigationItem.rightBarButtonItem = saveItem

        buildForm()
        populateFields()
        updateSaveEnabled()
    }

    // MARK: - Layout

    private func buildForm() {
        let stack = installScrollingStack(spacing: 20)

        photoView.heightAnchor.constraint(equalTo: photoView.widthAnchor, multiplier: 0.65).isActive = true
        photoButton.showsMenuAsPrimaryAction = true

        Theme.styleTextField(nameField)
        nameField.accessibilityLabel = "Name"
        nameField.placeholder = "Recipe name"
        nameField.autocapitalizationType = .words
        nameField.addAction(UIAction { [weak self] _ in self?.updateSaveEnabled() }, for: .editingChanged)

        categoryControl.accessibilityLabel = "Category"
        categoryControl.addAction(UIAction { [weak self] _ in self?.updatePhoto() }, for: .valueChanged)

        cookTimeStepper.accessibilityLabel = "Cook time"
        cookTimeStepper.minimumValue = 0
        cookTimeStepper.maximumValue = 600
        cookTimeStepper.stepValue = 5
        servingsStepper.accessibilityLabel = "Servings"
        servingsStepper.minimumValue = 1
        servingsStepper.maximumValue = 100
        for stepper in [cookTimeStepper, servingsStepper] {
            stepper.addAction(UIAction { [weak self] _ in self?.updateStepperLabels() }, for: .valueChanged)
        }

        vegetarianSwitch.accessibilityLabel = "Vegetarian"

        Theme.styleTextField(keywordsField)
        keywordsField.accessibilityLabel = "Keywords"
        keywordsField.placeholder = "e.g. pizza, flatbread"
        keywordsField.autocapitalizationType = .none

        // Return dismisses the keyboard in the single-line fields.
        for field in [nameField, keywordsField] {
            field.addAction(UIAction { _ in }, for: .editingDidEndOnExit)
        }

        ingredientsView.accessibilityLabel = "Ingredients"
        stepsView.accessibilityLabel = "Steps"
        [ingredientsView, stepsView].forEach(styleTextView)

        [photoView,
         photoButton,
         makeField("Name", nameField),
         makeField("Category", categoryControl),
         makeField("Cook time", makeRow([cookTimeLabel, cookTimeStepper])),
         makeField("Servings", makeRow([servingsLabel, servingsStepper])),
         makeRow([Theme.bodyLabel("Vegetarian"), vegetarianSwitch]),
         makeField("Keywords for photo matching (comma-separated)", keywordsField),
         makeField("Ingredients (one per line)", ingredientsView),
         makeField("Steps (one per line)", stepsView)].forEach(stack.addArrangedSubview)
        stack.setCustomSpacing(8, after: photoView)

        if existingRecipe != nil {
            let deleteButton = Theme.secondaryButton("Delete Recipe")
            deleteButton.configuration?.baseForegroundColor = .systemRed
            deleteButton.addAction(UIAction { [weak self] _ in self?.confirmDelete() }, for: .touchUpInside)
            stack.addArrangedSubview(deleteButton)
            stack.setCustomSpacing(32, after: stack.arrangedSubviews[stack.arrangedSubviews.count - 2])
        }
    }

    private func makeField(_ caption: String, _ control: UIView) -> UIStackView {
        let captionLabel = Theme.captionLabel(caption)
        captionLabel.numberOfLines = 0
        let group = UIStackView(arrangedSubviews: [captionLabel, control])
        group.axis = .vertical
        group.spacing = 6
        return group
    }

    /// A gray row with a label on the left and a control (stepper, switch) on the right.
    private func makeRow(_ views: [UIView]) -> UIStackView {
        let row = UIStackView(arrangedSubviews: views)
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8)
        row.backgroundColor = Theme.box
        return row
    }

    private func styleTextView(_ textView: UITextView) {
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.isScrollEnabled = false
        textView.backgroundColor = Theme.box
        textView.heightAnchor.constraint(greaterThanOrEqualToConstant: 110).isActive = true
    }

    // MARK: - Filling in and reading the form

    private func populateFields() {
        nameField.text = draft.name
        categoryControl.selectedSegmentIndex = RecipeCategory.allCases.firstIndex(of: draft.category) ?? 0
        cookTimeStepper.value = Double(draft.cookTimeMinutes)
        servingsStepper.value = Double(draft.servings)
        vegetarianSwitch.isOn = draft.isVegetarian
        keywordsField.text = draft.keywords.joined(separator: ", ")
        ingredientsView.text = draft.ingredients.joined(separator: "\n")
        stepsView.text = draft.steps.joined(separator: "\n")
        updateStepperLabels()
        updatePhoto()
    }

    private var selectedCategory: RecipeCategory {
        RecipeCategory.allCases[max(categoryControl.selectedSegmentIndex, 0)]
    }

    private var trimmedName: String {
        (nameField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func updateSaveEnabled() {
        saveItem.isEnabled = !trimmedName.isEmpty
    }

    private func updateStepperLabels() {
        cookTimeLabel.text = "\(Int(cookTimeStepper.value)) min"
        servingsLabel.text = "Serves \(Int(servingsStepper.value))"
    }

    private func updatePhoto() {
        let photo = draft.photo
        let placeholder = UIImage(systemName: iconName(for: selectedCategory))
        Theme.setImage(photo ?? placeholder, isPhoto: photo != nil, on: photoView)
        photoButton.configuration?.title = photo == nil ? "Add Photo" : "Change Photo"

        var actions = photoPicker.menuActions { [weak self] image in
            self?.draft.setPhoto(image)
            self?.updatePhoto()
        }
        if photo != nil {
            actions.append(UIAction(title: "Remove Photo", image: UIImage(systemName: "trash"),
                                    attributes: .destructive) { [weak self] _ in
                self?.draft.setPhoto(nil)
                self?.updatePhoto()
            })
        }
        photoButton.menu = UIMenu(children: actions)
    }

    /// New recipes use their category's icon. Existing ones keep a custom icon, but follow the category
    /// if they were using the old category's icon.
    private func iconName(for category: RecipeCategory) -> String {
        if existingRecipe == nil || draft.symbolName == draft.category.symbolName {
            return category.symbolName
        }
        return draft.symbolName
    }

    // MARK: - Actions

    private func save() {
        var recipe = draft
        recipe.name = trimmedName
        recipe.symbolName = iconName(for: selectedCategory)
        recipe.category = selectedCategory
        recipe.cookTimeMinutes = Int(cookTimeStepper.value)
        recipe.servings = Int(servingsStepper.value)
        recipe.isVegetarian = vegetarianSwitch.isOn
        recipe.keywords = Recipe.keywords(from: keywordsField.text ?? "")
        recipe.ingredients = Recipe.lines(from: ingredientsView.text)
        recipe.steps = Recipe.lines(from: stepsView.text)

        if existingRecipe == nil {
            RecipeStore.shared.add(recipe)
        } else {
            RecipeStore.shared.update(recipe)
        }
        dismiss(animated: true)
    }

    private func confirmDelete() {
        guard let recipe = existingRecipe else { return }
        let alert = UIAlertController(title: "Delete “\(recipe.name)”?",
                                      message: "This can't be undone.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            // Close the form first, so the detail screen underneath can go back once the recipe is gone.
            self?.dismiss(animated: true) {
                RecipeStore.shared.delete(id: recipe.id)
            }
        })
        present(alert, animated: true)
    }
}
