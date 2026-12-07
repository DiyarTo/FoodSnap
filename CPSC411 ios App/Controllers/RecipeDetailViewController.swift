import UIKit

final class RecipeDetailViewController: UIViewController {
    private let recipeID: UUID
    private var stack: UIStackView!

    init(recipeID: UUID) {
        self.recipeID = recipeID
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Edit", primaryAction: UIAction { [weak self] _ in self?.editTapped() })
        stack = installScrollingStack()
        // Edits are saved from a sheet, which doesn't trigger viewWillAppear, so listen for changes too.
        NotificationCenter.default.addObserver(self, selector: #selector(recipesDidChange),
                                               name: .recipesDidChange, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadContent()
    }

    @objc private func recipesDidChange() {
        guard RecipeStore.shared.recipe(withID: recipeID) != nil else {
            // The recipe was deleted.
            navigationController?.popViewController(animated: true)
            return
        }
        reloadContent()
    }

    private func reloadContent() {
        guard let recipe = RecipeStore.shared.recipe(withID: recipeID) else { return }
        title = recipe.name
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let imageView = Theme.recipeImageView()
        Theme.setImage(for: recipe, on: imageView)
        imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor, multiplier: 0.65).isActive = true

        let nameLabel = Theme.titleLabel(recipe.name)
        let categoryLabel = Theme.captionLabel(recipe.category.rawValue.uppercased())

        let statsRow = UIStackView(arrangedSubviews: [
            makeStat(value: "\(recipe.cookTimeMinutes) min", caption: "Cook time"),
            makeStat(value: "\(recipe.servings)", caption: "Servings"),
            makeStat(value: recipe.isVegetarian ? "Yes" : "No", caption: "Vegetarian")
        ])
        statsRow.axis = .horizontal
        statsRow.distribution = .fillEqually
        statsRow.spacing = 8

        let ingredientsText = recipe.ingredients.map { "•  \($0)" }.joined(separator: "\n")
        let ingredientsLabel = Theme.bodyLabel(ingredientsText)

        let stepsText = recipe.steps.enumerated()
            .map { "\($0.offset + 1).  \($0.element)" }
            .joined(separator: "\n\n")
        let stepsLabel = Theme.bodyLabel(stepsText)

        [imageView, categoryLabel, nameLabel, statsRow,
         Theme.sectionHeader("Ingredients"), ingredientsLabel,
         Theme.sectionHeader("Steps"), stepsLabel].forEach(stack.addArrangedSubview)

        stack.setCustomSpacing(4, after: categoryLabel)
        stack.setCustomSpacing(24, after: statsRow)
        stack.setCustomSpacing(24, after: ingredientsLabel)
    }

    private func makeStat(value: String, caption: String) -> UIView {
        let valueLabel = UILabel()
        valueLabel.text = value
        valueLabel.font = .preferredFont(forTextStyle: .body)
        valueLabel.adjustsFontForContentSizeCategory = true

        let captionLabel = Theme.captionLabel(caption)
        captionLabel.font = .preferredFont(forTextStyle: .caption1)

        let tile = UIStackView(arrangedSubviews: [valueLabel, captionLabel])
        tile.axis = .vertical
        tile.alignment = .center
        tile.spacing = 4
        tile.isLayoutMarginsRelativeArrangement = true
        tile.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 4, bottom: 12, trailing: 4)
        tile.backgroundColor = Theme.box
        tile.layer.cornerRadius = Theme.cornerRadius
        return tile
    }

    private func editTapped() {
        guard let recipe = RecipeStore.shared.recipe(withID: recipeID) else { return }
        let editVC = AddEditRecipeViewController(recipe: recipe)
        present(UINavigationController(rootViewController: editVC), animated: true)
    }
}
