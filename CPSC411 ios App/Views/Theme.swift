import SwiftUI

/// Shared colors and spacing.
enum Theme {
    static let accent = Color(uiColor: .darkGray)
    static let box = Color(white: 0.88)
    static let spacing: CGFloat = 16
    static let margin: CGFloat = 20
}

/// Full-width gray button.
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
    /// Enables `.buttonStyle(.box)`.
    static var box: BoxButtonStyle { BoxButtonStyle() }
}

extension View {
    /// Gray box behind a view.
    func boxed(padding: CGFloat = 8) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.box)
    }
}
