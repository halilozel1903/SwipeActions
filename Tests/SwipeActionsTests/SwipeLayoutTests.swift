import CoreGraphics
import SwiftUI
import Testing
@testable import SwipeActions

private func slots(_ style: SwipeRevealStyle, revealed: CGFloat, expanded: Int? = nil) -> [SwipeSlot] {
    SwipeLayout.slots(style: style, count: 3, actionWidth: 80, revealed: revealed, expandedIndex: expanded)
}

@Suite("Button layout")
struct SwipeLayoutTests {
    @Test func revealKeepsTheButtonsAtTheEdge() {
        let expected = [
            SwipeSlot(start: 0, width: 80),
            SwipeSlot(start: 80, width: 80),
            SwipeSlot(start: 160, width: 80),
        ]
        #expect(slots(.reveal, revealed: 100) == expected)
        #expect(slots(.reveal, revealed: 20) == expected)
    }

    @Test func dragHangsTheButtonsOffTheContent() {
        let expected = [
            SwipeSlot(start: -140, width: 80),
            SwipeSlot(start: -60, width: 80),
            SwipeSlot(start: 20, width: 80),
        ]
        #expect(slots(.drag, revealed: 100) == expected)
    }

    @Test func dragAndRevealMeetWhenFullyOpen() {
        #expect(slots(.drag, revealed: 240) == slots(.reveal, revealed: 240))
        #expect(slots(.drag, revealed: 240).last == SwipeSlot(start: 160, width: 80))
    }

    @Test func expandSharesTheUncoveredSpace() {
        let expected = [
            SwipeSlot(start: 0, width: 40),
            SwipeSlot(start: 40, width: 40),
            SwipeSlot(start: 80, width: 40),
        ]
        #expect(slots(.expand, revealed: 120) == expected)
        let widths: [CGFloat] = slots(.expand, revealed: 300).map(\.width)
        let expectedWidths: [CGFloat] = [100, 100, 100]
        #expect(widths == expectedWidths)
    }

    @Test func pastTheOpenWidthTheEdgeActionGrows() {
        let expected = [
            SwipeSlot(start: 0, width: 140),
            SwipeSlot(start: 140, width: 80),
            SwipeSlot(start: 220, width: 80),
        ]
        #expect(slots(.reveal, revealed: 300) == expected)
        #expect(slots(.drag, revealed: 300) == expected)
    }

    @Test func theExpandedActionTakesAllTheSpace() {
        for style in SwipeRevealStyle.allCases {
            let expected = [
                SwipeSlot(start: 0, width: 300),
                SwipeSlot(start: 300, width: 0),
                SwipeSlot(start: 300, width: 0),
            ]
            #expect(slots(style, revealed: 300, expanded: 0) == expected)
        }
    }

    @Test func aDestructiveActionThatIsNotFirstCanExpand() {
        let expected = [
            SwipeSlot(start: 300, width: 0),
            SwipeSlot(start: 0, width: 300),
            SwipeSlot(start: 300, width: 0),
        ]
        #expect(slots(.reveal, revealed: 300, expanded: 1) == expected)
    }

    @Test func anOutOfRangeExpandedIndexIsIgnored() {
        #expect(slots(.reveal, revealed: 100, expanded: 7) == slots(.reveal, revealed: 100))
    }

    @Test func noActionsNoSlots() {
        #expect(SwipeLayout.slots(style: .reveal, count: 0, actionWidth: 80, revealed: 100).isEmpty)
    }

    @Test func negativeRevealIsTreatedAsClosed() {
        let widths: [CGFloat] = slots(.expand, revealed: -50).map(\.width)
        let expected: [CGFloat] = [0, 0, 0]
        #expect(widths == expected)
    }

    @Test func slotsConvertToPhysicalPositions() {
        let slot = SwipeSlot(start: 20, width: 80)
        #expect(SwipeLayout.x(of: slot, on: .left, rowWidth: 400) == 20)
        #expect(SwipeLayout.x(of: slot, on: .right, rowWidth: 400) == 300)
    }

    @Test func labelsFadeInWithRoom() {
        #expect(SwipeLayout.labelOpacity(width: 0, actionWidth: 80) == 0)
        #expect(SwipeLayout.labelOpacity(width: 16, actionWidth: 80) == 0)
        #expect(abs(SwipeLayout.labelOpacity(width: 34, actionWidth: 80) - 0.5) < 0.001)
        #expect(SwipeLayout.labelOpacity(width: 80, actionWidth: 80) == 1)
        #expect(SwipeLayout.labelOpacity(width: 10, actionWidth: 0) == 1)
    }
}
