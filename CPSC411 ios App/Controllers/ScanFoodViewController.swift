import UIKit

/// Take or choose a photo of a dish, then find recipes in the cookbook that match it.
final class ScanFoodViewController: UIViewController {
    private lazy var photoPicker = PhotoPicker(presenter: self)
    private let photoView = Theme.recipeImageView()
    private let hintLabel = Theme.bodyLabel("Take or choose a photo of a dish, then find the recipes in your cookbook that match it.",
                                            color: .secondaryLabel)
    private let takePhotoButton = Theme.secondaryButton("Take Photo")
    private let choosePhotoButton = Theme.secondaryButton("Choose from Library")
    private let findButton = Theme.primaryButton("Find Matching Recipes")

    private var photo: UIImage? {
        didSet { updatePhoto() }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Scan Food"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .white
        buildLayout()
        updatePhoto()
    }

    private func buildLayout() {
        let stack = installScrollingStack()

        photoView.heightAnchor.constraint(equalTo: photoView.widthAnchor).isActive = true
        photoView.isAccessibilityElement = true

        // There's no camera in the Simulator, so the button is disabled there.
        takePhotoButton.isEnabled = PhotoPicker.isCameraAvailable
        takePhotoButton.addAction(UIAction { [weak self] _ in
            self?.photoPicker.takePhoto { [weak self] image in self?.photo = image }
        }, for: .touchUpInside)

        choosePhotoButton.addAction(UIAction { [weak self] _ in
            self?.photoPicker.chooseFromLibrary { [weak self] image in self?.photo = image }
        }, for: .touchUpInside)

        findButton.addAction(UIAction { [weak self] _ in self?.findMatches() }, for: .touchUpInside)

        let photoButtons = UIStackView(arrangedSubviews: [takePhotoButton, choosePhotoButton])
        photoButtons.axis = .horizontal
        photoButtons.distribution = .fillEqually
        photoButtons.spacing = 12

        [photoView, hintLabel, photoButtons, findButton].forEach(stack.addArrangedSubview)
        stack.setCustomSpacing(24, after: photoButtons)
    }

    private func updatePhoto() {
        Theme.setImage(photo ?? UIImage(systemName: "camera"), isPhoto: photo != nil, on: photoView)
        photoView.accessibilityLabel = photo == nil ? "No photo selected" : "Selected photo"
        findButton.isEnabled = photo != nil
    }

    private func findMatches() {
        guard let photo else { return }
        setSearching(true)
        Task {
            defer { setSearching(false) }
            do {
                let labels = try await FoodClassifier.labels(for: photo)
                navigationController?.pushViewController(MatchResultsViewController(photo: photo, labels: labels),
                                                         animated: true)
            } catch {
                askForDishName(because: error)
            }
        }
    }

    /// Fallback when the photo can't be recognized (always the case in the Simulator):
    /// the user types what the dish is, and recipes are matched against that instead.
    private func askForDishName(because error: Error) {
        let alert = UIAlertController(title: "Couldn't Analyze Photo",
                                      message: error.localizedDescription + "\n\nType what the dish is to find matching recipes.",
                                      preferredStyle: .alert)
        let find = UIAlertAction(title: "Find Recipes", style: .default) { [weak self, weak alert] _ in
            self?.showMatches(forTypedDishName: alert?.textFields?.first?.text ?? "")
        }
        find.isEnabled = false
        alert.addTextField { field in
            field.placeholder = "e.g. pizza, tacos, soup"
            field.autocapitalizationType = .none
            field.accessibilityLabel = "Dish name"
            field.addAction(UIAction { [weak field] _ in
                find.isEnabled = !(field?.text ?? "").trimmingCharacters(in: .whitespaces).isEmpty
            }, for: .editingChanged)
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(find)
        alert.preferredAction = find
        present(alert, animated: true)
    }

    private func showMatches(forTypedDishName name: String) {
        let dishName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let photo, !dishName.isEmpty else { return }
        navigationController?.pushViewController(MatchResultsViewController(photo: photo, typedDishName: dishName),
                                                 animated: true)
    }

    private func setSearching(_ searching: Bool) {
        findButton.configuration?.showsActivityIndicator = searching
        findButton.configuration?.title = searching ? "Finding Matches…" : "Find Matching Recipes"
        findButton.isEnabled = !searching && photo != nil
        choosePhotoButton.isEnabled = !searching
        takePhotoButton.isEnabled = !searching && PhotoPicker.isCameraAvailable
    }
}
