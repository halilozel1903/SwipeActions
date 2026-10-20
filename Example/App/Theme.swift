import SwiftUI

/// The look of the demo app.
enum Theme {
    static let accent = Color.indigo
    static let background = Color(.systemGroupedBackground)
    static let card = Color(.secondarySystemGroupedBackground)
    static let cardRadius: CGFloat = 18
}

extension View {
    /// The navigation bar every screen uses: an inline title on an always-visible bar background,
    /// so the title never fades away while scrolling.
    func demoNavigationBar(_ title: String) -> some View {
        self
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}

/// A small label that says the list shows made-up demo data.
struct DemoDataBadge: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.footnote.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.quaternary.opacity(0.6), in: Capsule())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
    }
}
