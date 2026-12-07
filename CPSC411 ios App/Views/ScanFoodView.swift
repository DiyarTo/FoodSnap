import SwiftUI

/// Take or choose a photo of a dish, then find the recipes in the cookbook that match it.
struct ScanFoodView: View {
    @Environment(Navigator.self) private var navigator
    @State private var photo: UIImage?
    @State private var isShowingLibrary = false
    @State private var isShowingCamera = false
    @State private var isSearching = false

    /// Set when recognition fails; shows the alert where the user can type the dish name instead.
    @State private var recognitionError: String?
    @State private var typedDishName = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                RecipeImage(photo: photo, symbolName: "camera")
                    .aspectRatio(1, contentMode: .fit)
                    .accessibilityElement()
                    .accessibilityLabel(photo == nil ? "No photo selected" : "Selected photo")

                Text("Take or choose a photo of a dish, then find the recipes in your cookbook that match it.")
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    // There's no camera in some Simulators, so the button is disabled there.
                    Button("Take Photo") { isShowingCamera = true }
                        .disabled(!PhotoSource.isCameraAvailable || isSearching)
                    Button("Choose from Library") { isShowingLibrary = true }
                        .disabled(isSearching)
                }

                Button(action: findMatches) {
                    if isSearching {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Finding Matches…")
                        }
                    } else {
                        Text("Find Matching Recipes")
                    }
                }
                .disabled(photo == nil || isSearching)
                .padding(.top, 8)
            }
            .buttonStyle(.box)
            .padding(Theme.margin)
        }
        .background(Color.white)
        .navigationTitle("Scan Food")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .photoSource(showLibrary: $isShowingLibrary, showCamera: $isShowingCamera) { photo = $0 }
        .alert("Couldn't Analyze Photo", isPresented: isShowingRecognitionError) {
            TextField("e.g. pizza, tacos, soup", text: $typedDishName)
                .textInputAutocapitalization(.never)
                .accessibilityLabel("Dish name")
            Button("Cancel", role: .cancel) {}
            Button("Find Recipes") { showMatches(forTypedDishName: typedDishName) }
                .disabled(typedDishName.trimmingCharacters(in: .whitespaces).isEmpty)
                .keyboardShortcut(.defaultAction)
        } message: {
            Text((recognitionError ?? "") + "\n\nType what the dish is to find matching recipes.")
        }
    }

    private var isShowingRecognitionError: Binding<Bool> {
        Binding(get: { recognitionError != nil }, set: { if !$0 { recognitionError = nil } })
    }

    private func findMatches() {
        guard let photo else { return }
        isSearching = true
        Task {
            defer { isSearching = false }
            do {
                let labels = try await FoodClassifier.labels(for: photo)
                navigator.path.append(.matches(MatchRequest(photo: photo, labels: labels)))
            } catch {
                // Fallback when the photo can't be recognized (always the case in the Simulator).
                typedDishName = ""
                recognitionError = error.localizedDescription
            }
        }
    }

    private func showMatches(forTypedDishName name: String) {
        let dishName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let photo, !dishName.isEmpty else { return }
        navigator.path.append(.matches(MatchRequest(photo: photo, typedDishName: dishName)))
    }
}
