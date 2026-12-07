import SwiftUI

/// The app's plain, wireframe-style look: gray boxes, square corners, black text, and system fonts
/// that follow the user's text size.
enum Theme {
    static let accent = Color(uiColor: .darkGray)
    static let box = Color(white: 0.88)
    static let spacing: CGFloat = 16
    static let margin: CGFloat = 20
}

/// The full-width gray button used throughout the app. Destructive buttons get red text.
struct BoxButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground(for: configuration))
            .frame(maxWidth: .infinity, minHeight: 22)
            .padding(.vertical, 9)
            .padding(.horizontal, 12)
            .background(Theme.box.opacity(configuration.isPressed ? 0.6 : (isEnabled ? 1 : 0.5)))
            .contentShape(Rectangle())
    }

    private func foreground(for configuration: Configuration) -> Color {
        guard isEnabled else { return .secondary }
        return configuration.role == .destructive ? .red : .black
    }
}

extension ButtonStyle where Self == BoxButtonStyle {
    static var box: BoxButtonStyle { BoxButtonStyle() }
}

extension View {
    /// A gray box behind a field, tile or row, filling the available width.
    func boxed(padding: CGFloat = 8) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.box)
    }
}
