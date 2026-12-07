import UIKit

final class HomeViewController: UIViewController {
    private let summaryLabel = Theme.bodyLabel(color: .secondaryLabel)
    private let mainStack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "FoodSnap"
        view.backgroundColor = .systemBackground
        navigationItem.backButtonDisplayMode = .minimal
        buildLayout()
        updateSpacing()
        registerForTraitChanges([UITraitVerticalSizeClass.self]) { (self: Self, _: UITraitCollection) in
            self.updateSpacing()
        }
        // Recipes added from the sheet don't trigger viewWillAppear, so listen for changes too.
        NotificationCenter.default.addObserver(self, selector: #selector(refreshSummary),
                                               name: .recipesDidChange, object: nil)
    }

    // Tighter spacing in landscape on iPhone so everything fits without scrolling.
    private func updateSpacing() {
        mainStack.spacing = traitCollection.verticalSizeClass == .compact ? 20 : 40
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
        textStack.alignment = .fill
        textStack.spacing = 12

        let buttonStack = UIStackView(arrangedSubviews: [scanButton, browseButton, addButton])
        buttonStack.axis = .vertical
        buttonStack.spacing = 12

        [textStack, buttonStack].forEach(mainStack.addArrangedSubview)
        mainStack.axis = .vertical
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        // When the content is taller than the screen (landscape, large text sizes) it scrolls
        // instead of squashing the buttons; when it fits, it stays vertically centered.
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(mainStack)

        let guide = view.safeAreaLayoutGuide
        let content = scrollView.contentLayoutGuide
        let frame = scrollView.frameLayoutGuide

        // Must outrank the labels' horizontal compression resistance (750). At .defaultHigh (also 750)
        // Auto Layout could size the stack to a label's one-line width, which cut off the description
        // and pushed content off-screen at large text sizes. Only the 500pt cap below may override it.
        let preferredWidth = mainStack.widthAnchor.constraint(equalTo: frame.widthAnchor,
                                                              constant: -2 * Theme.margin)
        preferredWidth.priority = .required - 1

        let fillScreen = content.heightAnchor.constraint(equalTo: frame.heightAnchor)
        fillScreen.priority = .defaultLow

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: guide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: guide.trailingAnchor),

            content.widthAnchor.constraint(equalTo: frame.widthAnchor),
            content.heightAnchor.constraint(greaterThanOrEqualTo: frame.heightAnchor),
            fillScreen,

            mainStack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            mainStack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            mainStack.widthAnchor.constraint(lessThanOrEqualToConstant: 500),
            preferredWidth,
            mainStack.topAnchor.constraint(greaterThanOrEqualTo: content.topAnchor, constant: Theme.margin),
            mainStack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -Theme.margin)
        ])
    }

    @objc private func refreshSummary() {
        let count = RecipeStore.shared.recipes.count
        summaryLabel.text = count == 1
            ? "You have 1 recipe in your cookbook."
            : "You have \(count) recipes in your cookbook."
    }

    private func presentAddRecipe() {
        let addVC = AddEditRecipeViewController(recipe: nil)
        present(UINavigationController(rootViewController: addVC), animated: true)
    }
}
