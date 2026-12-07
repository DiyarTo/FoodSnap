import UIKit

/// Recipes that match a scanned photo, best match first, with an option to save the photo as a new recipe.
final class MatchResultsViewController: UIViewController {
    private let photo: UIImage
    private let labels: [FoodLabel]
    /// Set when the user typed the dish name because the photo couldn't be recognized.
    private let typedDishName: String?
    private var matches: [RecipeMatch] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private static let cellID = "MatchCell"

    /// Matches for what Vision recognized in the photo.
    init(photo: UIImage, labels: [FoodLabel]) {
        self.photo = photo
        self.labels = labels
        self.typedDishName = nil
        super.init(nibName: nil, bundle: nil)
    }

    /// Matches for a dish name the user typed instead.
    init(photo: UIImage, typedDishName: String) {
        self.photo = photo
        self.labels = RecipeMatcher.labels(forTyped: typedDishName)
        self.typedDishName = typedDishName
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Matches"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .white
        buildLayout()
        refreshMatches()
        // Re-match when recipes change, e.g. after saving this photo as a new recipe.
        NotificationCenter.default.addObserver(self, selector: #selector(recipesDidChange),
                                               name: .recipesDidChange, object: nil)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Table header/footer views don't size themselves with Auto Layout, so fit them to the table width.
        if fitToWidth(tableView.tableHeaderView) { tableView.tableHeaderView = tableView.tableHeaderView }
        if fitToWidth(tableView.tableFooterView) { tableView.tableFooterView = tableView.tableFooterView }
    }

    @objc private func recipesDidChange() {
        refreshMatches()
    }

    private func refreshMatches() {
        matches = RecipeMatcher.matches(for: labels, in: RecipeStore.shared.recipes)
        tableView.reloadData()
    }

    private func buildLayout() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: Self.cellID)
        tableView.backgroundColor = .white
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.tableHeaderView = makeHeader()
        tableView.tableFooterView = makeFooter()
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeHeader() -> UIView {
        let photoView = Theme.recipeImageView()
        Theme.setImage(photo, isPhoto: true, on: photoView)
        photoView.heightAnchor.constraint(equalToConstant: 200).isActive = true

        let top = RecipeMatcher.topLabels(labels)
        let detectedText = if let typedDishName {
            "Recipes matching “\(typedDishName)”"
        } else if top.isEmpty {
            "FoodSnap couldn't recognize any food in this photo."
        } else {
            "Looks like: " + top.map { "\($0.name) (\(Self.percent($0.confidence)))" }.joined(separator: ", ")
        }
        let detectedLabel = Theme.bodyLabel(detectedText, color: .secondaryLabel)

        return wrap(UIStackView(arrangedSubviews: [photoView, detectedLabel]))
    }

    private func makeFooter() -> UIView {
        let addButton = Theme.secondaryButton("Add as New Recipe")
        addButton.addAction(UIAction { [weak self] _ in self?.addAsNewRecipe() }, for: .touchUpInside)
        return wrap(UIStackView(arrangedSubviews: [addButton]))
    }

    /// Puts a vertical stack inside a plain container with the standard margins.
    private func wrap(_ stack: UIStackView) -> UIView {
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        let container = UIView()
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: Theme.margin),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -Theme.margin),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: Theme.margin),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -Theme.margin)
        ])
        return container
    }

    /// Returns true if the view's height changed (the table then needs the view reassigned to notice).
    private func fitToWidth(_ view: UIView?) -> Bool {
        guard let view else { return false }
        let width = tableView.bounds.width
        let height = view.systemLayoutSizeFitting(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                                                  withHorizontalFittingPriority: .required,
                                                  verticalFittingPriority: .fittingSizeLevel).height
        guard view.frame.size != CGSize(width: width, height: height) else { return false }
        view.frame.size = CGSize(width: width, height: height)
        return true
    }

    /// Opens the new-recipe form with this photo, and a name and keywords taken from what was recognized or typed.
    private func addAsNewRecipe() {
        let suggestions = typedDishName.map { [$0.lowercased()] } ?? RecipeMatcher.topLabels(labels).map(\.name)
        var draft = Recipe.blank()
        draft.setPhoto(photo)
        draft.name = suggestions.first?.capitalized ?? ""
        draft.keywords = suggestions
        let form = AddEditRecipeViewController(recipe: nil, prefill: draft)
        present(UINavigationController(rootViewController: form), animated: true)
    }

    private static func percent(_ confidence: Float) -> String {
        "\(Int((confidence * 100).rounded()))%"
    }
}

extension MatchResultsViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        matches.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "Matching Recipes"
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        guard matches.isEmpty else { return nil }
        return typedDishName.map { "No recipes in your cookbook match “\($0)”." }
            ?? "No recipes in your cookbook match this photo."
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath)
        let match = matches[indexPath.row]
        // Percentages only mean something for photo recognition, not for a typed name.
        let secondaryText = typedDishName == nil
            ? "\(Self.percent(match.confidence)) match • \(match.recipe.summaryText)"
            : match.recipe.summaryText
        cell.configure(with: match.recipe, secondaryText: secondaryText)
        return cell
    }
}

extension MatchResultsViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let recipe = matches[indexPath.row].recipe
        navigationController?.pushViewController(RecipeDetailViewController(recipeID: recipe.id), animated: true)
    }
}
