import UIKit

final class ScanFoodViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Scan Food"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .white
        buildLayout()
    }

    private func buildLayout() {
        let stack = installScrollingStack()

        let photoView = Theme.recipeImageView()
        photoView.heightAnchor.constraint(equalTo: photoView.widthAnchor).isActive = true

        let findButton = Theme.primaryButton("Find Matching Recipes")
        findButton.addAction(UIAction { [weak self] _ in
            self?.navigationController?.pushViewController(MatchResultsViewController(), animated: true)
        }, for: .touchUpInside)

        [photoView, findButton].forEach(stack.addArrangedSubview)
    }
}
