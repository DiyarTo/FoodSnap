import UIKit

final class HomeViewController: UIViewController {
    private let summaryLabel = Theme.bodyLabel(color: .secondaryLabel)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "FoodSnap"
        view.backgroundColor = .systemBackground
        navigationItem.backButtonDisplayMode = .minimal
        buildLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshSummary()
    }

    private func buildLayout() {
        let headline = Theme.sectionHeader("Snap a dish, find the recipe.")
        headline.textAlignment = .center
        headline.numberOfLines = 0

        let description = Theme.bodyLabel("Take a photo of any food and FoodSnap will match it to recipes in your cookbook so you can make it yourself.",
                                          color: .secondaryLabel)
        description.textAlignment = .center
        summaryLabel.textAlignment = .center

        let scanButton = Theme.primaryButton("Scan Food")
        scanButton.addAction(UIAction { [weak self] _ in
            self?.navigationController?.pushViewController(ScanFoodViewController(), animated: true)
        }, for: .touchUpInside)

        let browseButton = Theme.secondaryButton("Browse Recipes")
        browseButton.addAction(UIAction { [weak self] _ in
            self?.navigationController?.pushViewController(RecipeListViewController(), animated: true)
        }, for: .touchUpInside)

        let addButton = Theme.secondaryButton("Add Recipe")
        addButton.addAction(UIAction { [weak self] _ in
            self?.presentAddRecipe()
        }, for: .touchUpInside)

        let textStack = UIStackView(arrangedSubviews: [headline, description, summaryLabel])
        textStack.axis = .vertical
        textStack.alignment = .center
        textStack.spacing = 12

        let buttonStack = UIStackView(arrangedSubviews: [scanButton, browseButton, addButton])
        buttonStack.axis = .vertical
        buttonStack.spacing = 12

        let mainStack = UIStackView(arrangedSubviews: [textStack, buttonStack])
        mainStack.axis = .vertical
        mainStack.spacing = 40
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mainStack)

        let guide = view.safeAreaLayoutGuide

        let preferredWidth = mainStack.widthAnchor.constraint(equalTo: guide.widthAnchor,
                                                              constant: -2 * Theme.margin)
        preferredWidth.priority = .defaultHigh

        NSLayoutConstraint.activate([
            mainStack.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            mainStack.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            mainStack.widthAnchor.constraint(lessThanOrEqualToConstant: 500),
            preferredWidth,
            mainStack.topAnchor.constraint(greaterThanOrEqualTo: guide.topAnchor, constant: Theme.margin),
            mainStack.bottomAnchor.constraint(lessThanOrEqualTo: guide.bottomAnchor, constant: -Theme.margin)
        ])
    }

    private func refreshSummary() {
        let count = RecipeStore.shared.recipes.count
        summaryLabel.text = "You have \(count) recipes in your cookbook."
    }

    private func presentAddRecipe() {
        let addVC = AddEditRecipeViewController(recipe: nil)
        present(UINavigationController(rootViewController: addVC), animated: true)
    }
}
