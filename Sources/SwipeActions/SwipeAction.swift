import SwiftUI

/// What an action does, which decides how the row reacts when it runs.
public enum SwipeActionRole: Sendable, Hashable {
    /// The row closes after the action runs.
    case normal
    /// The row slides out and collapses before the action runs, so the action can remove the
    /// item from your data. Destructive actions are red unless you give them another tint.
    case destructive
}

/// One button revealed behind a swipeable view.
///
/// ```swift
/// SwipeAction("Archive", systemImage: "archivebox.fill", tint: .indigo) {
///     inbox.archive(mail)
/// }
/// ```
///
/// The first action of an edge is the one closest to that edge of the screen, and the one a full
/// swipe runs.
public struct SwipeAction {
    /// The title, shown under the icon and used as the VoiceOver action name.
    public let title: Text
    /// An SF Symbol shown above the title.
    public let systemImage: String?
    /// The background color of the button.
    public let tint: Color
    /// Whether the action removes the row.
    public let role: SwipeActionRole
    /// The code that runs when the button is tapped, picked from the accessibility actions, or
    /// triggered by a full swipe.
    public let action: @MainActor () -> Void

    let customLabel: AnyView?

    /// An action with a title and an optional SF Symbol.
    public init(
        _ title: LocalizedStringKey,
        systemImage: String? = nil,
        tint: Color? = nil,
        role: SwipeActionRole = .normal,
        action: @escaping @MainActor () -> Void
    ) {
        self.title = Text(title)
        self.systemImage = systemImage
        self.tint = tint ?? Self.defaultTint(for: role)
        self.role = role
        self.action = action
        self.customLabel = nil
    }

    /// An action whose title is a string you computed, shown as is.
    @_disfavoredOverload
    public init<Title: StringProtocol>(
        _ title: Title,
        systemImage: String? = nil,
        tint: Color? = nil,
        role: SwipeActionRole = .normal,
        action: @escaping @MainActor () -> Void
    ) {
        self.title = Text(title)
        self.systemImage = systemImage
        self.tint = tint ?? Self.defaultTint(for: role)
        self.role = role
        self.action = action
        self.customLabel = nil
    }

    /// An action with a label you draw yourself. The title is still used for VoiceOver.
    public init<Label: View>(
        _ title: LocalizedStringKey,
        tint: Color? = nil,
        role: SwipeActionRole = .normal,
        action: @escaping @MainActor () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.title = Text(title)
        self.systemImage = nil
        self.tint = tint ?? Self.defaultTint(for: role)
        self.role = role
        self.action = action
        self.customLabel = AnyView(label())
    }

    /// The tint an action gets when you give it none: red for destructive actions, gray otherwise.
    public static func defaultTint(for role: SwipeActionRole) -> Color {
        role == .destructive ? .red : .gray
    }
}

/// Builds the actions of one edge from a list of ``SwipeAction`` values, with `if`, `if`/`else`,
/// `switch` and `for` loops.
@resultBuilder
public enum SwipeActionBuilder {
    public static func buildExpression(_ action: SwipeAction) -> [SwipeAction] {
        [action]
    }

    public static func buildExpression(_ actions: [SwipeAction]) -> [SwipeAction] {
        actions
    }

    public static func buildBlock(_ parts: [SwipeAction]...) -> [SwipeAction] {
        parts.flatMap { $0 }
    }

    public static func buildOptional(_ part: [SwipeAction]?) -> [SwipeAction] {
        part ?? []
    }

    public static func buildEither(first part: [SwipeAction]) -> [SwipeAction] {
        part
    }

    public static func buildEither(second part: [SwipeAction]) -> [SwipeAction] {
        part
    }

    public static func buildArray(_ parts: [[SwipeAction]]) -> [SwipeAction] {
        parts.flatMap { $0 }
    }

    public static func buildLimitedAvailability(_ part: [SwipeAction]) -> [SwipeAction] {
        part
    }
}
