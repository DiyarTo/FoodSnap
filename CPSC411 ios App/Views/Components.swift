import SwiftUI

/// A recipe photo filling its frame, or an SF Symbol centered on gray when there's no photo.
/// Size it from outside, e.g. `.aspectRatio(1 / 0.65, contentMode: .fit)` or `.frame(height: 200)`.
struct RecipeImage: View {
    let photo: UIImage?
    let symbolName: String

    var body: some View {
        Theme.box
            .overlay {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: symbolName)
                        .font(.system(size: 56, weight: .light))
                        .foregroundStyle(.secondary)
                }
            }
            .clipped()
    }
}

/// One recipe in a list: its photo thumbnail or icon, its name, and a summary line.
struct RecipeRow: View {
    let recipe: Recipe
    /// Replaces the summary line, e.g. "93% match • Dinner • 35 min • Serves 4".
    var detail: String?

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(recipe.name)
                Text(detail ?? recipe.summaryText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var thumbnail: some View {
        if let image = recipe.photoThumbnail {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 44, height: 44)
                .clipped()
        } else {
            Image(systemName: recipe.symbolName)
                .font(.system(size: 20))
                .foregroundStyle(.secondary)
        }
    }
}

/// A gray caption above a control, as used in the recipe form.
struct CaptionedField<Content: View>: View {
    let caption: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            content
        }
    }
}
