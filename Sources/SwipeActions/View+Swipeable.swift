import SwiftUI

/// A frozen swipe, for previews and screenshots.
public struct SwipeDebugProgress: Sendable, Hashable {
    /// The edge whose actions are uncovered.
    public var edge: SwipeEdge
    /// How far the view is moved, as a fraction of its width from 0 to 1.
    public var progress: Double

    public init(edge: SwipeEdge, progress: Double) {
        self.edge = edge
        self.progress = progress
    }
}

private struct SwipeOptionsKey: EnvironmentKey {
    static let defaultValue = SwipeOptions.default
}

private struct SwipeGroupKey: EnvironmentKey {
    static let defaultValue: SwipeGroup? = nil
}

private struct SwipeDebugProgressKey: EnvironmentKey {
    static let defaultValue: SwipeDebugProgress? = nil
}

extension EnvironmentValues {
    /// The options swipeable views in this environment use.
    public var swipeOptions: SwipeOptions {
        get { self[SwipeOptionsKey.self] }
        set { self[SwipeOptionsKey.self] = newValue }
    }

    /// The group swipeable views in this environment report to, if any.
    public var swipeGroup: SwipeGroup? {
        get { self[SwipeGroupKey.self] }
        set { self[SwipeGroupKey.self] = newValue }
    }

    var swipeDebugProgress: SwipeDebugProgress? {
        get { self[SwipeDebugProgressKey.self] }
        set { self[SwipeDebugProgressKey.self] = newValue }
    }
}

extension View {
    /// Adds swipe actions to any view: drag it sideways to uncover the buttons, tap one to run it,
    /// or swipe all the way to run the first action of that edge.
    ///
    /// ```swift
    /// MailCard(mail)
    ///     .swipeable {
    ///         SwipeAction("Unread", systemImage: "envelope.badge.fill", tint: .blue) { mail.isRead.toggle() }
    ///     } trailing: {
    ///         SwipeAction("Delete", systemImage: "trash.fill", role: .destructive) { inbox.delete(mail) }
    ///         SwipeAction("Archive", systemImage: "archivebox.fill", tint: .indigo) { inbox.archive(mail) }
    ///     }
    /// ```
    ///
    /// Unlike SwiftUI's `swipeActions`, this works outside `List`: on cards in a `ScrollView`, in a
    /// `LazyVStack` or a plain `VStack`.
    ///
    /// - Parameters:
    ///   - leading: The actions on the leading edge, uncovered by swiping towards the trailing edge.
    ///     The first one is closest to the edge and is the one a full swipe runs.
    ///   - trailing: The actions on the trailing edge, uncovered by swiping towards the leading edge.
    public func swipeable(
        @SwipeActionBuilder leading: () -> [SwipeAction] = { [] },
        @SwipeActionBuilder trailing: () -> [SwipeAction] = { [] }
    ) -> some View {
        modifier(SwipeableModifier(explicitID: nil, leading: leading(), trailing: trailing()))
    }

    /// Adds swipe actions to a view with a stable id, so a ``SwipeGroup`` can open and close it
    /// from code, and a row that scrolls away and back keeps its state.
    public func swipeable<ID: Hashable>(
        id: ID,
        @SwipeActionBuilder leading: () -> [SwipeAction] = { [] },
        @SwipeActionBuilder trailing: () -> [SwipeAction] = { [] }
    ) -> some View {
        modifier(SwipeableModifier(explicitID: AnyHashable(id), leading: leading(), trailing: trailing()))
    }

    /// Sets the options of the swipeable views inside this view.
    public func swipeOptions(_ options: SwipeOptions) -> some View {
        environment(\.swipeOptions, options)
    }

    /// Sets how the buttons of the swipeable views inside this view appear.
    public func swipeStyle(_ style: SwipeRevealStyle) -> some View {
        transformEnvironment(\.swipeOptions) { $0.style = style }
    }

    /// Sets the shape of the buttons of the swipeable views inside this view.
    public func swipeButtonShape(_ shape: SwipeButtonShape) -> some View {
        transformEnvironment(\.swipeOptions) { $0.buttonShape = shape }
    }

    /// Sets the edges where a full swipe runs the first action.
    public func swipeFullSwipe(_ edges: SwipeEdges) -> some View {
        transformEnvironment(\.swipeOptions) { $0.fullSwipeEdges = edges }
    }

    /// Joins the swipeable views inside this view to `group`: only one of them is open at a time,
    /// and a tap anywhere in this view closes the open one.
    public func swipeGroup(_ group: SwipeGroup) -> some View {
        modifier(SwipeGroupModifier(group: group))
    }

    /// Freezes the swipeable view at `progress` (a fraction of its width) towards `edge`, for
    /// previews and screenshots. Past the full swipe threshold the edge action shows expanded.
    /// The view ignores drags while it is frozen; pass nil to unfreeze it.
    public func swipeDebugProgress(_ progress: Double?, edge: SwipeEdge = .trailing) -> some View {
        environment(\.swipeDebugProgress, progress.map { SwipeDebugProgress(edge: edge, progress: $0) })
    }
}

/// Closes the group's open row on any tap inside the container.
private struct SwipeGroupModifier: ViewModifier {
    let group: SwipeGroup

    func body(content: Content) -> some View {
        content
            .environment(\.swipeGroup, group)
            .simultaneousGesture(
                TapGesture().onEnded { group.close() },
                including: group.isAnyRowOpen ? .all : .subviews
            )
    }
}
