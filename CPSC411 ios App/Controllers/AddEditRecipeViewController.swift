import UIKit

final class AddEditRecipeViewController: UIViewController {
    private let existingRecipe: Recipe?

    private let nameField = UITextField()
    private let ingredientsView = UITextView()
    private let stepsView = UITextView()

    init(recipe: Recipe?) {
        self.existingRecipe = recipe
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = existingRecipe == nil ? "New Recipe" : "Edit Recipe"
        view.backgroundColor = .white

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .save, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })

        buildForm()
        populateFields()
    }

    private func buildForm() {
        let stack = installScrollingStack(spacing: 20)

        nameField.borderStyle = .none
        nameField.backgroundColor = Theme.box
        nameField.autocapitalizationType = .words
        nameField.heightAnchor.constraint(equalToConstant: 40).isActive = true

        [ingredientsView, stepsView].forEach(styleTextView)

        [makeField("Name", nameField),
         makeField("Ingredients", ingredientsView),
         makeField("Recipe", stepsView)].forEach(stack.addArrangedSubview)
    }

    private func makeField(_ caption: String, _ control: UIView) -> UIStackView {
        let group = UIStackView(arrangedSubviews: [Theme.captionLabel(caption), control])
        group.axis = .vertical
        group.spacing = 6
        return group
    }

    private func styleTextView(_ textView: UITextView) {
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.isScrollEnabled = false
        textView.backgroundColor = Theme.box
        textView.heightAnchor.constraint(greaterThanOrEqualToConstant: 110).isActive = true
    }

    private func populateFields() {
        nameField.text = existingRecipe?.name
        ingredientsView.text = existingRecipe?.ingredients.joined(separator: "\n")
        stepsView.text = existingRecipe?.steps.joined(separator: "\n")
    }
}
