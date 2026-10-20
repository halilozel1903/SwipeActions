import SwiftUI

/// The edge of a view an action belongs to, in reading order: `leading` is the left edge in
/// left-to-right languages and the right edge in right-to-left languages.
public enum SwipeEdge: Sendable, Hashable, CaseIterable {
    case leading
    case trailing
}

/// A set of edges, for example the edges that allow a full swipe.
public struct SwipeEdges: OptionSet, Sendable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let leading = SwipeEdges(rawValue: 1 << 0)
    public static let trailing = SwipeEdges(rawValue: 1 << 1)
    public static let all: SwipeEdges = [.leading, .trailing]

    /// Whether the set holds `edge`.
    public func includes(_ edge: SwipeEdge) -> Bool {
        switch edge {
        case .leading: contains(SwipeEdges.leading)
        case .trailing: contains(SwipeEdges.trailing)
        }
    }
}

/// How the buttons appear while the view slides.
public enum SwipeRevealStyle: Sendable, Hashable, CaseIterable {
    /// The buttons stay in place under the view, which slides away to uncover them.
    case reveal
    /// The buttons are attached to the edge of the view and slide in with it.
    case drag
    /// The buttons share the uncovered space and grow with it.
    case expand
}

/// What the default button label shows.
public enum SwipeActionLabelStyle: Sendable, Hashable {
    /// The SF Symbol above the title (the title alone when an action has no symbol).
    case titleAndIcon
    /// Only the SF Symbol (the title when an action has no symbol). VoiceOver still reads the title.
    case iconOnly
    /// Only the title.
    case titleOnly
}

/// The shape of the buttons.
public enum SwipeButtonShape: Sendable, Hashable {
    /// Edge-to-edge rectangles, like the rows of Mail.
    case rectangle
    /// Separate rounded buttons with a gap between them, which suits cards.
    case rounded(cornerRadius: CGFloat = 16, spacing: CGFloat = 8)

    var spacing: CGFloat {
        switch self {
        case .rectangle: 0
        case let .rounded(_, spacing): max(0, spacing)
        }
    }
}

/// Everything that tunes how swipeable views look and behave. Set it for a whole screen with
/// `swipeOptions(_:)` or change one value with modifiers such as
/// `swipeStyle(_:)`.
public struct SwipeOptions: Sendable, Hashable {
    /// How the buttons appear while the view slides. Defaults to ``SwipeRevealStyle/reveal``.
    public var style: SwipeRevealStyle
    /// The width of one button when the row is open. Defaults to 78 points.
    public var actionWidth: CGFloat
    /// The edges where swiping far enough runs the edge's first action. Defaults to both.
    public var fullSwipeEdges: SwipeEdges
    /// How far, as a fraction of the view's width, a full swipe has to go. Defaults to 0.6.
    /// The distance never drops below the open width plus half a button.
    public var fullSwipeThreshold: Double
    /// Whether dragging past the buttons, or towards an edge with no actions, gets harder the
    /// further it goes instead of stopping dead. Defaults to `true`.
    public var rubberBanding: Bool
    /// Whether crossing the full swipe threshold plays a haptic. Defaults to `true`.
    public var hapticsEnabled: Bool
    /// What the default button label shows. Defaults to ``SwipeActionLabelStyle/titleAndIcon``.
    public var labelStyle: SwipeActionLabelStyle
    /// The shape of the buttons. Defaults to ``SwipeButtonShape/rectangle``.
    public var buttonShape: SwipeButtonShape
    /// The corner radius the view and its buttons are clipped to, for cards. Defaults to 0.
    public var cornerRadius: CGFloat
    /// Whether running a normal action closes the row. Defaults to `true`.
    public var closesOnAction: Bool
    /// Whether VoiceOver reads the view as one element that carries the actions. Defaults to
    /// `true`; turn it off when the view has controls of its own that must stay reachable.
    public var combinesAccessibilityChildren: Bool
    /// The distance a finger travels before a horizontal swipe starts, so vertical scrolling
    /// keeps working. Defaults to 12 points.
    public var minimumDragDistance: CGFloat

    public init(
        style: SwipeRevealStyle = .reveal,
        actionWidth: CGFloat = 78,
        fullSwipeEdges: SwipeEdges = .all,
        fullSwipeThreshold: Double = 0.6,
        rubberBanding: Bool = true,
        hapticsEnabled: Bool = true,
        labelStyle: SwipeActionLabelStyle = .titleAndIcon,
        buttonShape: SwipeButtonShape = .rectangle,
        cornerRadius: CGFloat = 0,
        closesOnAction: Bool = true,
        combinesAccessibilityChildren: Bool = true,
        minimumDragDistance: CGFloat = 12
    ) {
        self.style = style
        self.actionWidth = actionWidth
        self.fullSwipeEdges = fullSwipeEdges
        self.fullSwipeThreshold = fullSwipeThreshold
        self.rubberBanding = rubberBanding
        self.hapticsEnabled = hapticsEnabled
        self.labelStyle = labelStyle
        self.buttonShape = buttonShape
        self.cornerRadius = cornerRadius
        self.closesOnAction = closesOnAction
        self.combinesAccessibilityChildren = combinesAccessibilityChildren
        self.minimumDragDistance = minimumDragDistance
    }

    /// Edge-to-edge rectangular buttons that stay in place under the row, like Mail.
    public static let `default` = SwipeOptions()

    /// Rounded buttons with gaps and rounded corners, for cards in a `ScrollView`.
    public static let cards = SwipeOptions(
        style: .drag,
        buttonShape: .rounded(cornerRadius: 18, spacing: 8),
        cornerRadius: 18
    )
}
