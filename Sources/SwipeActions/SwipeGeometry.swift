import SwiftUI

/// A physical side of a view. Edges (leading and trailing) follow the reading order; sides do
/// not, so all the offset math works on sides and RTL support is one mapping.
enum SwipeSide: Sendable, Hashable {
    case left
    case right

    /// The sign of the offset that uncovers this side: moving the view right uncovers the left
    /// side.
    var sign: CGFloat {
        self == .left ? 1 : -1
    }
}

/// Where a row comes to rest when a drag ends.
enum SwipeRest: Sendable, Hashable {
    case closed
    case open(SwipeSide)
    case fullSwipe(SwipeSide)
}

/// The pure offset and threshold math of one swipeable view: how far it may move, where it
/// rubber bands, when a full swipe triggers and where a drag settles. Offsets are physical: a
/// positive offset moves the view right and uncovers the buttons on its left side.
struct SwipeGeometry: Sendable, Hashable {
    var width: CGFloat
    var leftCount: Int
    var rightCount: Int
    var actionWidth: CGFloat
    var leftFullSwipe: Bool
    var rightFullSwipe: Bool
    var fullSwipeThreshold: Double
    var rubberBanding: Bool

    init(
        width: CGFloat,
        leftCount: Int,
        rightCount: Int,
        actionWidth: CGFloat = 78,
        leftFullSwipe: Bool = true,
        rightFullSwipe: Bool = true,
        fullSwipeThreshold: Double = 0.6,
        rubberBanding: Bool = true
    ) {
        self.width = max(0, width)
        self.leftCount = max(0, leftCount)
        self.rightCount = max(0, rightCount)
        self.actionWidth = max(0, actionWidth)
        self.leftFullSwipe = leftFullSwipe
        self.rightFullSwipe = rightFullSwipe
        self.fullSwipeThreshold = fullSwipeThreshold
        self.rubberBanding = rubberBanding
    }

    /// The geometry of a view with `leadingCount` and `trailingCount` actions, laid out in
    /// `layoutDirection`.
    init(
        width: CGFloat,
        leadingCount: Int,
        trailingCount: Int,
        options: SwipeOptions,
        layoutDirection: LayoutDirection
    ) {
        let leadingIsLeft = Self.side(of: .leading, in: layoutDirection) == .left
        self.init(
            width: width,
            leftCount: leadingIsLeft ? leadingCount : trailingCount,
            rightCount: leadingIsLeft ? trailingCount : leadingCount,
            actionWidth: options.actionWidth,
            leftFullSwipe: options.fullSwipeEdges.includes(Self.edge(of: .left, in: layoutDirection)),
            rightFullSwipe: options.fullSwipeEdges.includes(Self.edge(of: .right, in: layoutDirection)),
            fullSwipeThreshold: options.fullSwipeThreshold,
            rubberBanding: options.rubberBanding
        )
    }

    // MARK: Edges and sides

    /// The physical side an edge is on.
    static func side(of edge: SwipeEdge, in direction: LayoutDirection) -> SwipeSide {
        switch (edge, direction) {
        case (.leading, .rightToLeft): .right
        case (.trailing, .rightToLeft): .left
        case (.leading, _): .left
        case (.trailing, _): .right
        }
    }

    /// The edge a physical side belongs to.
    static func edge(of side: SwipeSide, in direction: LayoutDirection) -> SwipeEdge {
        switch (side, direction) {
        case (.left, .rightToLeft): .trailing
        case (.right, .rightToLeft): .leading
        case (.left, _): .leading
        case (.right, _): .trailing
        }
    }

    /// The side an offset uncovers, or nil when the view is at rest.
    static func revealedSide(for offset: CGFloat) -> SwipeSide? {
        if offset > 0 { return .left }
        if offset < 0 { return .right }
        return nil
    }

    // MARK: Distances

    /// The number of actions on a side.
    func count(on side: SwipeSide) -> Int {
        side == .left ? leftCount : rightCount
    }

    /// Whether swiping far enough on a side runs its first action.
    func allowsFullSwipe(on side: SwipeSide) -> Bool {
        count(on: side) > 0 && (side == .left ? leftFullSwipe : rightFullSwipe)
    }

    /// The distance the view moves to show a side's buttons: the buttons side by side, never
    /// wider than the view.
    func openWidth(on side: SwipeSide) -> CGFloat {
        let total = CGFloat(count(on: side)) * actionWidth
        return width > 0 ? min(total, width) : total
    }

    /// The distance a drag has to reach for a full swipe on a side: the threshold fraction of the
    /// width, but at least the open width plus half a button, and at most the width.
    func fullSwipeDistance(on side: SwipeSide) -> CGFloat {
        let fraction = CGFloat(min(max(fullSwipeThreshold, 0), 1))
        let distance = max(width * fraction, openWidth(on: side) + actionWidth / 2)
        return width > 0 ? min(distance, width) : distance
    }

    // MARK: Dragging

    /// Rubber banding: how far the view moves when the finger has gone `excess` points past a
    /// limit. The result grows ever more slowly and never reaches `dimension`.
    static func rubberBand(_ excess: CGFloat, dimension: CGFloat, coefficient: CGFloat = 0.55) -> CGFloat {
        guard excess > 0, dimension > 0 else { return 0 }
        return (1 - 1 / (excess * coefficient / dimension + 1)) * dimension
    }

    /// The offset to show for a proposed offset (where the finger is): free up to the open width,
    /// or up to the full width on a side that allows a full swipe, then rubber banded, or stopped
    /// when rubber banding is off. A side with no actions only rubber bands.
    func clamped(_ proposed: CGFloat) -> CGFloat {
        guard let side = Self.revealedSide(for: proposed) else { return 0 }
        let distance = abs(proposed)
        let limit = allowsFullSwipe(on: side) ? width : openWidth(on: side)
        let resolved: CGFloat
        if distance <= limit {
            resolved = distance
        } else if rubberBanding {
            resolved = limit + Self.rubberBand(distance - limit, dimension: max(width, 1))
        } else {
            resolved = limit
        }
        return resolved * side.sign
    }

    /// Whether an offset is past the full swipe threshold of the side it uncovers.
    func isFullSwipe(_ offset: CGFloat) -> Bool {
        guard width > 0, let side = Self.revealedSide(for: offset), allowsFullSwipe(on: side) else {
            return false
        }
        return abs(offset) >= fullSwipeDistance(on: side)
    }

    /// Where the view settles when the finger lifts at `offset`, with the drag's momentum
    /// carrying it to `predictedOffset`: a full swipe past the threshold, otherwise open when the
    /// momentum carries it past half the open width, otherwise closed.
    func settle(offset: CGFloat, predictedOffset: CGFloat) -> SwipeRest {
        guard let side = Self.revealedSide(for: offset), count(on: side) > 0 else { return .closed }
        if isFullSwipe(offset) { return .fullSwipe(side) }
        let projected = predictedOffset * side.sign
        return projected >= openWidth(on: side) / 2 ? .open(side) : .closed
    }

    /// The offset of a resting state.
    func restingOffset(for rest: SwipeRest) -> CGFloat {
        switch rest {
        case .closed: 0
        case let .open(side): openWidth(on: side) * side.sign
        case let .fullSwipe(side): width * side.sign
        }
    }

    /// The offset a frozen debug progress shows: `progress` of the width towards `edge`.
    func debugOffset(progress: Double, edge: SwipeEdge, layoutDirection: LayoutDirection) -> CGFloat {
        let side = Self.side(of: edge, in: layoutDirection)
        guard count(on: side) > 0 else { return 0 }
        return width * CGFloat(min(max(progress, 0), 1)) * side.sign
    }
}

/// The frame of one button along the swipe axis, measured inwards from the edge of the view it
/// sits on: `start` 0 touches the screen edge, larger values are closer to the content.
struct SwipeSlot: Sendable, Hashable {
    var start: CGFloat
    var width: CGFloat
}

/// The pure layout of the buttons on one side.
enum SwipeLayout {
    /// The button frames on a side with `count` actions when `revealed` points are uncovered.
    /// Action 0 is the edge action, the one closest to the screen edge.
    ///
    /// - reveal: the buttons stay at the edge and are uncovered from the edge inwards.
    /// - drag: the buttons hang off the content and slide in with it.
    /// - expand: the buttons share the uncovered space.
    ///
    /// Past the open width the edge action grows to fill the gap. The `expandedIndex` action
    /// (the edge action during a full swipe, or a destructive action removing its row) takes all
    /// of the uncovered space.
    static func slots(
        style: SwipeRevealStyle,
        count: Int,
        actionWidth: CGFloat,
        revealed: CGFloat,
        expandedIndex: Int? = nil
    ) -> [SwipeSlot] {
        guard count > 0 else { return [] }
        let revealed = max(0, revealed)
        let width = max(0, actionWidth)
        let total = width * CGFloat(count)

        if let expandedIndex, (0..<count).contains(expandedIndex) {
            return (0..<count).map { index in
                index == expandedIndex ? SwipeSlot(start: 0, width: revealed) : SwipeSlot(start: revealed, width: 0)
            }
        }

        switch style {
        case .expand:
            let each = revealed / CGFloat(count)
            return (0..<count).map { SwipeSlot(start: each * CGFloat($0), width: each) }
        case .reveal, .drag:
            if revealed >= total {
                let extra = revealed - total
                return (0..<count).map { index in
                    index == 0
                        ? SwipeSlot(start: 0, width: width + extra)
                        : SwipeSlot(start: extra + width * CGFloat(index), width: width)
                }
            }
            if style == .reveal {
                return (0..<count).map { SwipeSlot(start: width * CGFloat($0), width: width) }
            }
            return (0..<count).map { SwipeSlot(start: revealed - total + width * CGFloat($0), width: width) }
        }
    }

    /// The physical x of a slot's left side in a view `rowWidth` wide.
    static func x(of slot: SwipeSlot, on side: SwipeSide, rowWidth: CGFloat) -> CGFloat {
        side == .left ? slot.start : rowWidth - slot.start - slot.width
    }

    /// How opaque a button's label is in a slot `width` wide: hidden in a sliver, fully shown
    /// once there is room for most of the label.
    static func labelOpacity(width: CGFloat, actionWidth: CGFloat) -> Double {
        guard actionWidth > 0 else { return 1 }
        let progress = (width - 16) / (actionWidth * 0.45)
        return Double(min(max(progress, 0), 1))
    }
}
