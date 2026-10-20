import CoreGraphics
import SwiftUI
import Testing
@testable import SwipeActions

/// A row 400 points wide with two leading and three trailing actions, 80 points each.
private func makeGeometry(
    width: CGFloat = 400,
    left: Int = 2,
    right: Int = 3,
    leftFullSwipe: Bool = true,
    rightFullSwipe: Bool = true,
    threshold: Double = 0.6,
    rubberBanding: Bool = true
) -> SwipeGeometry {
    SwipeGeometry(
        width: width,
        leftCount: left,
        rightCount: right,
        actionWidth: 80,
        leftFullSwipe: leftFullSwipe,
        rightFullSwipe: rightFullSwipe,
        fullSwipeThreshold: threshold,
        rubberBanding: rubberBanding
    )
}

private func isClose(_ lhs: CGFloat, _ rhs: CGFloat, tolerance: CGFloat = 0.001) -> Bool {
    abs(lhs - rhs) <= tolerance
}

@Suite("Edges and sides")
struct EdgeTests {
    @Test func leftToRightMapsLeadingToLeft() {
        #expect(SwipeGeometry.side(of: .leading, in: .leftToRight) == .left)
        #expect(SwipeGeometry.side(of: .trailing, in: .leftToRight) == .right)
        #expect(SwipeGeometry.edge(of: .left, in: .leftToRight) == .leading)
        #expect(SwipeGeometry.edge(of: .right, in: .leftToRight) == .trailing)
    }

    @Test func rightToLeftMirrorsEdges() {
        #expect(SwipeGeometry.side(of: .leading, in: .rightToLeft) == .right)
        #expect(SwipeGeometry.side(of: .trailing, in: .rightToLeft) == .left)
        #expect(SwipeGeometry.edge(of: .left, in: .rightToLeft) == .trailing)
        #expect(SwipeGeometry.edge(of: .right, in: .rightToLeft) == .leading)
    }

    @Test func optionsMapToSidesInRightToLeft() {
        let options = SwipeOptions(actionWidth: 70, fullSwipeEdges: .leading)
        let geometry = SwipeGeometry(
            width: 300,
            leadingCount: 1,
            trailingCount: 3,
            options: options,
            layoutDirection: .rightToLeft
        )
        // Leading is on the right in RTL: one action there, and the full swipe with it.
        #expect(geometry.rightCount == 1)
        #expect(geometry.leftCount == 3)
        #expect(geometry.rightFullSwipe)
        #expect(!geometry.leftFullSwipe)
    }

    @Test func optionsMapToSidesInLeftToRight() {
        let geometry = SwipeGeometry(
            width: 300,
            leadingCount: 1,
            trailingCount: 3,
            options: SwipeOptions(fullSwipeEdges: .trailing),
            layoutDirection: .leftToRight
        )
        #expect(geometry.leftCount == 1)
        #expect(geometry.rightCount == 3)
        #expect(!geometry.leftFullSwipe)
        #expect(geometry.rightFullSwipe)
    }

    @Test func revealedSideFollowsTheOffsetSign() {
        #expect(SwipeGeometry.revealedSide(for: 12) == .left)
        #expect(SwipeGeometry.revealedSide(for: -12) == .right)
        #expect(SwipeGeometry.revealedSide(for: 0) == nil)
    }

    @Test func swipeEdgesIncludes() {
        #expect(SwipeEdges.all.includes(.leading))
        #expect(SwipeEdges.all.includes(.trailing))
        #expect(!SwipeEdges.leading.includes(.trailing))
        #expect(!SwipeEdges().includes(.leading))
    }
}

@Suite("Distances")
struct DistanceTests {
    @Test func openWidthIsTheButtonsSideBySide() {
        let geometry = makeGeometry()
        #expect(geometry.openWidth(on: .left) == 160)
        #expect(geometry.openWidth(on: .right) == 240)
    }

    @Test func openWidthNeverExceedsTheRow() {
        let geometry = makeGeometry(width: 200, right: 4)
        #expect(geometry.openWidth(on: .right) == 200)
    }

    @Test func fullSwipeDistanceUsesTheThreshold() {
        let geometry = makeGeometry()
        // 60 % of 400 = 240 beats 160 + 40 on the left.
        #expect(geometry.fullSwipeDistance(on: .left) == 240)
    }

    @Test func fullSwipeDistanceStaysPastTheOpenWidth() {
        let geometry = makeGeometry()
        // On the right, 240 + half a button (280) beats 60 % of the width.
        #expect(geometry.fullSwipeDistance(on: .right) == 280)
    }

    @Test func fullSwipeDistanceIsCappedAtTheWidth() {
        let geometry = makeGeometry(width: 250, right: 3)
        #expect(geometry.fullSwipeDistance(on: .right) == 250)
    }

    @Test func noFullSwipeOnASideWithoutActions() {
        let geometry = makeGeometry(left: 0)
        #expect(!geometry.allowsFullSwipe(on: .left))
        #expect(geometry.allowsFullSwipe(on: .right))
    }
}

@Suite("Rubber banding and clamping")
struct ClampingTests {
    @Test func rubberBandStartsAtZeroAndSlowsDown() {
        #expect(SwipeGeometry.rubberBand(0, dimension: 400) == 0)
        #expect(SwipeGeometry.rubberBand(-10, dimension: 400) == 0)
        let small = SwipeGeometry.rubberBand(20, dimension: 400)
        let large = SwipeGeometry.rubberBand(200, dimension: 400)
        #expect(small > 0 && small < 20)
        #expect(large > small && large < 200)
        // Each extra point moves the view less than the one before.
        let first = SwipeGeometry.rubberBand(50, dimension: 400)
        let second = SwipeGeometry.rubberBand(100, dimension: 400) - first
        #expect(second < first)
    }

    @Test func rubberBandNeverReachesTheDimension() {
        #expect(SwipeGeometry.rubberBand(1_000_000, dimension: 400) < 400)
    }

    @Test func rubberBandMatchesTheFormula() {
        // (1 - 1 / (100 * 0.55 / 400 + 1)) * 400
        let expected: CGFloat = (1 - 1 / (100 * 0.55 / 400 + 1)) * 400
        #expect(isClose(SwipeGeometry.rubberBand(100, dimension: 400), expected))
    }

    @Test func dragsFreelyWithinTheOpenWidth() {
        let geometry = makeGeometry(leftFullSwipe: false, rightFullSwipe: false)
        #expect(geometry.clamped(100) == 100)
        #expect(geometry.clamped(-200) == -200)
        #expect(geometry.clamped(0) == 0)
    }

    @Test func rubberBandsPastTheOpenWidthWithoutFullSwipe() {
        let geometry = makeGeometry(leftFullSwipe: false, rightFullSwipe: false)
        let shown = geometry.clamped(260)
        #expect(shown > 160 && shown < 260)
        #expect(isClose(shown, 160 + SwipeGeometry.rubberBand(100, dimension: 400)))
        let trailing = geometry.clamped(-300)
        #expect(trailing < -240 && trailing > -300)
    }

    @Test func stopsDeadWithoutRubberBanding() {
        let geometry = makeGeometry(leftFullSwipe: false, rubberBanding: false)
        #expect(geometry.clamped(260) == 160)
        #expect(geometry.clamped(-1000) == -400)
    }

    @Test func movesLinearlyUpToTheWidthWithFullSwipe() {
        let geometry = makeGeometry()
        #expect(geometry.clamped(380) == 380)
        #expect(geometry.clamped(-400) == -400)
        let past = geometry.clamped(450)
        #expect(past > 400 && past < 450)
    }

    @Test func aSideWithoutActionsOnlyRubberBands() {
        let geometry = makeGeometry(left: 0)
        let shown = geometry.clamped(100)
        #expect(shown > 0 && shown < 50)
        let stopped = makeGeometry(left: 0, rubberBanding: false)
        #expect(stopped.clamped(100) == 0)
    }
}

@Suite("Full swipe")
struct FullSwipeTests {
    @Test func triggersAtTheThreshold() {
        let geometry = makeGeometry()
        #expect(!geometry.isFullSwipe(239))
        #expect(geometry.isFullSwipe(240))
        #expect(!geometry.isFullSwipe(-279))
        #expect(geometry.isFullSwipe(-280))
    }

    @Test func neverTriggersWhenTurnedOff() {
        let geometry = makeGeometry(leftFullSwipe: false)
        #expect(!geometry.isFullSwipe(400))
        #expect(geometry.isFullSwipe(-400))
    }

    @Test func neverTriggersWithoutAWidth() {
        let geometry = makeGeometry(width: 0)
        #expect(!geometry.isFullSwipe(-500))
    }

    @Test func neverTriggersAtRest() {
        #expect(!makeGeometry().isFullSwipe(0))
    }
}

@Suite("Settling")
struct SettleTests {
    @Test func aShortDragCloses() {
        let geometry = makeGeometry()
        #expect(geometry.settle(offset: -40, predictedOffset: -60) == .closed)
        #expect(geometry.settle(offset: 30, predictedOffset: 50) == .closed)
    }

    @Test func pastHalfTheOpenWidthOpens() {
        let geometry = makeGeometry()
        #expect(geometry.settle(offset: -130, predictedOffset: -140) == .open(.right))
        #expect(geometry.settle(offset: 90, predictedOffset: 90) == .open(.left))
    }

    @Test func aFlickOpensFromAShortDrag() {
        let geometry = makeGeometry()
        #expect(geometry.settle(offset: -50, predictedOffset: -320) == .open(.right))
    }

    @Test func aFlickBackClosesAnOpenRow() {
        let geometry = makeGeometry()
        #expect(geometry.settle(offset: -200, predictedOffset: 40) == .closed)
    }

    @Test func pastTheThresholdIsAFullSwipe() {
        let geometry = makeGeometry()
        #expect(geometry.settle(offset: -300, predictedOffset: -300) == .fullSwipe(.right))
        #expect(geometry.settle(offset: 250, predictedOffset: 100) == .fullSwipe(.left))
    }

    @Test func farWithoutFullSwipeOpens() {
        let geometry = makeGeometry(rightFullSwipe: false)
        #expect(geometry.settle(offset: -300, predictedOffset: -350) == .open(.right))
    }

    @Test func aSideWithoutActionsCloses() {
        let geometry = makeGeometry(left: 0)
        #expect(geometry.settle(offset: 20, predictedOffset: 400) == .closed)
    }

    @Test func atRestStaysClosed() {
        #expect(makeGeometry().settle(offset: 0, predictedOffset: -500) == .closed)
    }

    @Test func restingOffsets() {
        let geometry = makeGeometry()
        #expect(geometry.restingOffset(for: .closed) == 0)
        #expect(geometry.restingOffset(for: .open(.left)) == 160)
        #expect(geometry.restingOffset(for: .open(.right)) == -240)
        #expect(geometry.restingOffset(for: .fullSwipe(.left)) == 400)
        #expect(geometry.restingOffset(for: .fullSwipe(.right)) == -400)
    }

    @Test func debugOffsetFollowsTheEdgeAndDirection() {
        let geometry = makeGeometry()
        #expect(geometry.debugOffset(progress: 0.5, edge: .trailing, layoutDirection: .leftToRight) == -200)
        #expect(geometry.debugOffset(progress: 0.5, edge: .leading, layoutDirection: .leftToRight) == 200)
        #expect(geometry.debugOffset(progress: 0.5, edge: .trailing, layoutDirection: .rightToLeft) == 200)
        #expect(geometry.debugOffset(progress: 2, edge: .trailing, layoutDirection: .leftToRight) == -400)
        #expect(makeGeometry(left: 0).debugOffset(progress: 0.5, edge: .leading, layoutDirection: .leftToRight) == 0)
    }
}
