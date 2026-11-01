import UIKit

final class MatchResultsViewController: UIViewController {
    private let recipes = RecipeStore.shared.recipes
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private static let cellID = "MatchCell"

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Matches"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .white
        buildLayout()
    }

    private func buildLayout() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: Self.cellID)
        tableView.backgroundColor = .white
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}

extension MatchResultsViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        recipes.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath)
        cell.configure(with: recipes[indexPath.row])
        return cell
    }
}

extension MatchResultsViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let recipe = recipes[indexPath.row]
        navigationController?.pushViewController(RecipeDetailViewController(recipeID: recipe.id), animated: true)
    }
}
