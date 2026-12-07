import UIKit

enum Theme {
    static let accent = UIColor.darkGray

    static let box = UIColor(white: 0.88, alpha: 1)
    static let spacing: CGFloat = 16
    static let margin: CGFloat = 20
    static let cornerRadius: CGFloat = 0

    static func primaryButton(_ title: String) -> UIButton {
        plainBoxButton(title)
    }

    static func secondaryButton(_ title: String) -> UIButton {
        plainBoxButton(title)
    }

    private static func plainBoxButton(_ title: String) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.baseBackgroundColor = box
        config.baseForegroundColor = .black
        config.cornerStyle = .fixed
        config.background.cornerRadius = 0
        config.buttonSize = .medium
        return UIButton(configuration: config)
    }

    static func titleLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .title2)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }

    static func sectionHeader(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        return label
    }

    static func bodyLabel(_ text: String = "", color: UIColor = .label) -> UILabel {
        let label = UILabel()
        label.text = text
        label.textColor = color
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }

    static func captionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.textColor = .secondaryLabel
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }

    static func recipeImageView() -> UIImageView {
        let imageView = UIImageView()
        imageView.backgroundColor = box
        imageView.layer.cornerRadius = cornerRadius
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }

    /// Photos fill the frame; SF Symbol placeholders sit centered at a fixed size.
    static func setImage(_ image: UIImage?, isPhoto: Bool, on imageView: UIImageView) {
        imageView.image = image
        if isPhoto {
            imageView.contentMode = .scaleAspectFill
            imageView.preferredSymbolConfiguration = nil
        } else {
            imageView.contentMode = .center
            imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 56, weight: .light)
            imageView.tintColor = .secondaryLabel
        }
    }

    /// Shows the recipe's photo, or its icon if it doesn't have one.
    static func setImage(for recipe: Recipe, on imageView: UIImageView) {
        let photo = recipe.photo
        setImage(photo ?? recipe.symbolImage, isPhoto: photo != nil, on: imageView)
    }

    static func styleTextField(_ field: UITextField) {
        field.borderStyle = .none
        field.backgroundColor = box
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 8, height: 1))
        field.leftViewMode = .always
        field.heightAnchor.constraint(greaterThanOrEqualToConstant: 40).isActive = true
    }
}

extension UIFont {
    func bold() -> UIFont {
        guard let descriptor = fontDescriptor.withSymbolicTraits(.traitBold) else { return self }
        return UIFont(descriptor: descriptor, size: 0)
    }
}

extension UIViewController {
    func installScrollingStack(spacing: CGFloat = Theme.spacing) -> UIStackView {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: Theme.margin),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -Theme.margin),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: Theme.margin),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -Theme.margin),

            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -2 * Theme.margin)
        ])

        return stack
    }
}

extension UITableViewCell {
    func configure(with recipe: Recipe, secondaryText: String? = nil) {
        var content = defaultContentConfiguration()
        content.text = recipe.name
        content.secondaryText = secondaryText ?? recipe.summaryText
        content.secondaryTextProperties.color = .secondaryLabel
        if let thumbnail = recipe.photoThumbnail {
            content.image = thumbnail
        } else {
            content.image = recipe.symbolImage
            content.imageProperties.tintColor = .secondaryLabel
            content.imageProperties.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 20)
        }
        content.imageProperties.maximumSize = CGSize(width: 44, height: 44)
        content.imageProperties.reservedLayoutSize = CGSize(width: 44, height: 44)
        content.imageProperties.cornerRadius = Theme.cornerRadius
        contentConfiguration = content
        backgroundColor = Theme.box
        accessoryType = .disclosureIndicator
    }
}
