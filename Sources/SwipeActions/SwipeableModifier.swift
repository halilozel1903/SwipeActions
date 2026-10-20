import SwiftUI

/// The modifier behind `swipeable(leading:trailing:)`.
///
/// The row is laid out left to right internally so offsets and drag translations are physical;
/// the content and the button labels keep the caller's layout direction, and
/// ``SwipeGeometry`` maps leading and trailing to sides.
@MainActor
struct SwipeableModifier: ViewModifier {
    let explicitID: AnyHashable?
    let leading: [SwipeAction]
    let trailing: [SwipeAction]

    @Environment(\.swipeOptions) private var options
    @Environment(\.swipeGroup) private var group
    @Environment(\.swipeDebugProgress) private var debugProgress
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var fallbackID = UUID()
    @State private var offset: CGFloat = 0
    @State private var dragStartOffset: CGFloat?
    @State private var dragAxis: Axis?
    @State private var size: CGSize = .zero
    @State private var isPastFullSwipe = false
    @State private var removal: Removal = .none
    @State private var removingIndex: Int?
    @GestureState private var isGestureActive = false

    private enum Removal {
        case none
        case sliding
        case collapsing
    }

    private struct AccessibleAction {
        var side: SwipeSide
        var index: Int
    }

    func body(content: Content) -> some View {
        let geometry = self.geometry
        let shown = displayedOffset(in: geometry)
        let isFullSwipe = geometry.isFullSwipe(shown)

        return ZStack(alignment: .topLeading) {
            actionLayer(offset: shown, isFullSwipe: isFullSwipe, geometry: geometry)
            content
                .environment(\.layoutDirection, layoutDirection)
                .overlay {
                    if needsTapCatcher(shown: shown) {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { tapWhileOpen() }
                    }
                }
                .offset(x: shown)
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { newSize in
            size = newSize
        }
        .contentShape(Rectangle())
        .simultaneousGesture(dragGesture, including: isDragEnabled ? .all : .subviews)
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: removalHeight, alignment: .top)
        .clipShape(RoundedRectangle(cornerRadius: options.cornerRadius, style: .continuous))
        .opacity(removal == .collapsing ? 0 : 1)
        .sensoryFeedback(.impact(weight: .medium), trigger: isPastFullSwipe) { old, new in
            options.hapticsEnabled && new && !old
        }
        .accessibilityElement(children: options.combinesAccessibilityChildren ? .combine : .contain)
        .accessibilityActions {
            ForEach(accessibleActions.indices, id: \.self) { position in
                let item = accessibleActions[position]
                let action = actions(on: item.side)[item.index]
                Button {
                    run(action, side: item.side, index: item.index, fromFullSwipe: false)
                } label: {
                    action.title
                }
            }
        }
        .onChange(of: group?.openRow) { _, openRow in
            syncWithGroup(openRow, animated: true)
        }
        .onChange(of: isGestureActive) { _, isActive in
            if !isActive { dragCancelled() }
        }
        .onChange(of: size.width) { _, _ in
            snapOpenRowToWidth()
        }
        .onAppear {
            syncWithGroup(group?.openRow, animated: false)
        }
    }

    // MARK: State

    private var rowID: AnyHashable {
        explicitID ?? AnyHashable(fallbackID)
    }

    private var geometry: SwipeGeometry {
        SwipeGeometry(
            width: size.width,
            leadingCount: leading.count,
            trailingCount: trailing.count,
            options: options,
            layoutDirection: layoutDirection
        )
    }

    private func displayedOffset(in geometry: SwipeGeometry) -> CGFloat {
        if let debugProgress {
            return geometry.debugOffset(
                progress: debugProgress.progress,
                edge: debugProgress.edge,
                layoutDirection: layoutDirection
            )
        }
        return offset
    }

    private func actions(on side: SwipeSide) -> [SwipeAction] {
        SwipeGeometry.edge(of: side, in: layoutDirection) == .leading ? leading : trailing
    }

    private var accessibleActions: [AccessibleAction] {
        let leadingSide = SwipeGeometry.side(of: .leading, in: layoutDirection)
        let trailingSide = SwipeGeometry.side(of: .trailing, in: layoutDirection)
        return leading.indices.map { AccessibleAction(side: leadingSide, index: $0) }
            + trailing.indices.map { AccessibleAction(side: trailingSide, index: $0) }
    }

    private var isDragEnabled: Bool {
        !(leading.isEmpty && trailing.isEmpty) && debugProgress == nil && removal == .none
    }

    private var removalHeight: CGFloat? {
        switch removal {
        case .none: nil
        case .sliding: size.height
        case .collapsing: 0
        }
    }

    private var animation: Animation {
        reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.36, dampingFraction: 0.86)
    }

    /// A transparent layer over the content that turns a tap into "close": over an open row, and
    /// over every other row of the group while one is open.
    private func needsTapCatcher(shown: CGFloat) -> Bool {
        guard debugProgress == nil, removal == .none else { return false }
        if shown != 0 { return true }
        if let openRow = group?.openRow, openRow.id != rowID { return true }
        return false
    }

    // MARK: Buttons

    @ViewBuilder
    private func actionLayer(offset shown: CGFloat, isFullSwipe: Bool, geometry: SwipeGeometry) -> some View {
        if let side = SwipeGeometry.revealedSide(for: shown), geometry.count(on: side) > 0, size.width > 0 {
            let revealed = abs(shown)
            let sideActions = actions(on: side)
            let expandedIndex: Int? = removingIndex ?? (isFullSwipe ? 0 : nil)
            let slots = SwipeLayout.slots(
                style: options.style,
                count: sideActions.count,
                actionWidth: options.actionWidth,
                revealed: revealed,
                expandedIndex: expandedIndex
            )
            ZStack(alignment: .topLeading) {
                ForEach(slots.indices, id: \.self) { index in
                    let slot = slots[index]
                    actionButton(sideActions[index], index: index, side: side, slot: slot, isExpanded: expandedIndex == index)
                        .frame(width: max(0, slot.width), height: size.height)
                        .offset(x: SwipeLayout.x(of: slot, on: side, rowWidth: size.width))
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .mask(alignment: side == .left ? .leading : .trailing) {
                Rectangle().frame(width: min(revealed, size.width))
            }
            .accessibilityHidden(true)
        }
    }

    private func actionButton(_ action: SwipeAction, index: Int, side: SwipeSide, slot: SwipeSlot, isExpanded: Bool) -> some View {
        let spacing = options.buttonShape.spacing
        let visibleWidth = max(0, slot.width - spacing)
        // An expanded button keeps its label next to the content, as Mail does.
        let labelAlignment: Alignment = isExpanded ? (side == .left ? .trailing : .leading) : .center
        return Button {
            run(action, side: side, index: index, fromFullSwipe: false)
        } label: {
            ZStack(alignment: labelAlignment) {
                buttonBackground(action.tint)
                label(for: action)
                    .frame(width: min(visibleWidth, options.actionWidth))
                    .opacity(SwipeLayout.labelOpacity(width: visibleWidth, actionWidth: options.actionWidth))
            }
            // The gap between buttons, and between the buttons and the content, sits on the
            // content side of each button.
            .padding(side == .left ? .trailing : .leading, spacing)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(removal != .none)
    }

    @ViewBuilder
    private func buttonBackground(_ tint: Color) -> some View {
        switch options.buttonShape {
        case .rectangle:
            Rectangle().fill(tint)
        case let .rounded(cornerRadius, _):
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(tint)
        }
    }

    @ViewBuilder
    private func label(for action: SwipeAction) -> some View {
        if let customLabel = action.customLabel {
            customLabel
                .environment(\.layoutDirection, layoutDirection)
        } else {
            let showsIcon = action.systemImage != nil && options.labelStyle != .titleOnly
            let showsTitle = options.labelStyle != .iconOnly || action.systemImage == nil
            VStack(spacing: 4) {
                if showsIcon, let systemImage = action.systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 19, weight: .semibold))
                }
                if showsTitle {
                    action.title
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .environment(\.layoutDirection, layoutDirection)
        }
    }

    // MARK: Dragging

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: options.minimumDragDistance, coordinateSpace: .local)
            .updating($isGestureActive) { _, isActive, _ in
                isActive = true
            }
            .onChanged { value in
                dragChanged(translation: value.translation)
            }
            .onEnded { value in
                dragEnded(predictedTranslation: value.predictedEndTranslation.width)
            }
    }

    private func dragChanged(translation: CGSize) {
        guard isDragEnabled else { return }
        if dragAxis == nil {
            // Decide once per drag: a mostly vertical drag belongs to the scroll view.
            dragAxis = abs(translation.width) > abs(translation.height) ? .horizontal : .vertical
            if dragAxis == .horizontal {
                dragStartOffset = offset
                group?.rowWillBeginSwiping(rowID)
            }
        }
        guard dragAxis == .horizontal, let start = dragStartOffset else { return }
        let geometry = self.geometry
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            offset = geometry.clamped(start + translation.width)
        }
        isPastFullSwipe = geometry.isFullSwipe(offset)
    }

    private func dragEnded(predictedTranslation: CGFloat) {
        guard dragAxis == .horizontal, let start = dragStartOffset else {
            resetDrag()
            return
        }
        resetDrag()
        settle(geometry.settle(offset: offset, predictedOffset: start + predictedTranslation))
    }

    /// The gesture ended without `onEnded`, for example because the scroll view took over.
    private func dragCancelled() {
        guard dragAxis != nil else { return }
        let wasHorizontal = dragAxis == .horizontal
        resetDrag()
        if wasHorizontal {
            settle(geometry.settle(offset: offset, predictedOffset: offset))
        }
    }

    private func resetDrag() {
        dragAxis = nil
        dragStartOffset = nil
    }

    private func settle(_ rest: SwipeRest) {
        switch rest {
        case .closed:
            close(notifyingGroup: true)
        case let .open(side):
            isPastFullSwipe = false
            withAnimation(animation) {
                offset = geometry.restingOffset(for: rest)
            }
            group?.rowDidOpen(rowID, edge: SwipeGeometry.edge(of: side, in: layoutDirection))
        case let .fullSwipe(side):
            if let action = actions(on: side).first {
                run(action, side: side, index: 0, fromFullSwipe: true)
            } else {
                close(notifyingGroup: true)
            }
        }
    }

    // MARK: Opening, closing and running actions

    private func close(notifyingGroup: Bool) {
        isPastFullSwipe = false
        withAnimation(animation) {
            offset = 0
        }
        if notifyingGroup {
            group?.rowDidClose(rowID)
        }
    }

    private func tapWhileOpen() {
        if offset != 0 {
            close(notifyingGroup: true)
        } else {
            group?.close()
        }
    }

    /// Follows the group: opens this row when the group names it, closes it when the group names
    /// another row or none.
    private func syncWithGroup(_ openRow: SwipeGroup.OpenRow?, animated: Bool) {
        guard debugProgress == nil, removal == .none, dragAxis == nil else { return }
        if let openRow, openRow.id == rowID {
            let side = SwipeGeometry.side(of: openRow.edge, in: layoutDirection)
            guard geometry.count(on: side) > 0 else { return }
            let target = geometry.restingOffset(for: .open(side))
            guard offset != target else { return }
            if animated {
                withAnimation(animation) { offset = target }
            } else {
                offset = target
            }
        } else if offset != 0 {
            close(notifyingGroup: false)
        }
    }

    /// An open row whose width changed (first layout, rotation, a resized container) moves to the
    /// open width for its new size, which can differ when the buttons are wider than the row was.
    private func snapOpenRowToWidth() {
        guard debugProgress == nil, removal == .none, dragAxis == nil,
              let side = SwipeGeometry.revealedSide(for: offset) else { return }
        let target = geometry.restingOffset(for: .open(side))
        if offset != target {
            offset = target
        }
    }

    private func run(_ action: SwipeAction, side: SwipeSide, index: Int, fromFullSwipe: Bool) {
        guard removal == .none else { return }
        isPastFullSwipe = false
        guard action.role == .destructive else {
            action.action()
            if options.closesOnAction || fromFullSwipe {
                close(notifyingGroup: true)
            }
            return
        }

        // Destructive: slide the content out with the action expanded behind it, collapse the
        // row, then run the action so it can remove the item.
        group?.rowDidClose(rowID)
        removingIndex = index
        removal = .sliding
        let distance = size.width > 0 ? size.width : 1000
        let slide: Animation = reduceMotion ? .easeOut(duration: 0.15) : .easeOut(duration: 0.24)
        withAnimation(slide) {
            offset = distance * side.sign
        } completion: {
            withAnimation(.easeInOut(duration: reduceMotion ? 0.12 : 0.22)) {
                removal = .collapsing
            } completion: {
                actions(on: side)[index].action()
                // When the action keeps the item, the row comes back closed.
                withAnimation(animation) {
                    removal = .none
                    removingIndex = nil
                    offset = 0
                }
            }
        }
    }
}
