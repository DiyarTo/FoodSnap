import UIKit

/// Every recipe in the cookbook. Swipe a row left to delete it.
final class RecipeListViewController: UIViewController {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private lazy var dataSource = makeDataSource()
    private let emptyLabel = Theme.bodyLabel("No recipes yet. Tap + to add one.", color: .secondaryLabel)
    private static let cellID = "RecipeCell"

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Recipes"
        view.backgroundColor = .white
        navigationItem.backButtonDisplayMode = .minimal

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add,
            primaryAction: UIAction { [weak self] _ in self?.presentAddRecipe() })

        buildLayout()
        applySnapshot(animated: false)
        NotificationCenter.default.addObserver(self, selector: #selector(recipesDidChange),
                                               name: .recipesDidChange, object: nil)
    }

    private func buildLayout() {
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: Self.cellID)
        tableView.backgroundColor = .white
        tableView.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.textAlignment = .center
        emptyLabel.backgroundColor = .white
        tableView.backgroundView = emptyLabel
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    /// Rows are identified by recipe ID, so adds, edits and deletes animate.
    private func makeDataSource() -> UITableViewDiffableDataSource<Int, UUID> {
        UITableViewDiffableDataSource(tableView: tableView) { tableView, indexPath, id in
            let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath)
            if let recipe = RecipeStore.shared.recipe(withID: id) {
                cell.configure(with: recipe)
            }
            return cell
        }
    }

    private func applySnapshot(animated: Bool) {
        let ids = RecipeStore.shared.recipes.map(\.id)
        let previousIDs = Set(dataSource.snapshot().itemIdentifiers)
        var snapshot = NSDiffableDataSourceSnapshot<Int, UUID>()
        snapshot.appendSections([0])
        snapshot.appendItems(ids)
        // Rows that were already showing get redrawn in case the recipe was edited.
        snapshot.reconfigureItems(ids.filter(previousIDs.contains))
        dataSource.apply(snapshot, animatingDifferences: animated)
        emptyLabel.isHidden = !ids.isEmpty
    }

    @objc private func recipesDidChange() {
        applySnapshot(animated: true)
    }

    private func presentAddRecipe() {
        let addVC = AddEditRecipeViewController(recipe: nil)
        present(UINavigationController(rootViewController: addVC), animated: true)
    }
}

extension RecipeListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath) else { return }
        navigationController?.pushViewController(RecipeDetailViewController(recipeID: id), animated: true)
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard let id = dataSource.itemIdentifier(for: indexPath) else { return nil }
        let delete = UIContextualAction(style: .destructive, title: "Delete") { _, _, completion in
            RecipeStore.shared.delete(id: id)
            completion(true)
        }
        delete.image = UIImage(systemName: "trash")
        return UISwipeActionsConfiguration(actions: [delete])
    }
}
