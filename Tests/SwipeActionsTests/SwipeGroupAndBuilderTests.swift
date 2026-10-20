import SwiftUI
import Testing
@testable import SwipeActions

@MainActor
@Suite("SwipeGroup")
struct SwipeGroupTests {
    @Test func startsClosed() {
        let group = SwipeGroup()
        #expect(group.openRow == nil)
        #expect(!group.isAnyRowOpen)
    }

    @Test func opensOneRowAtATime() {
        let group = SwipeGroup()
        group.open("first", edge: .trailing)
        #expect(group.isOpen("first"))
        group.open("second", edge: .leading)
        #expect(group.isOpen("second"))
        #expect(!group.isOpen("first"))
        #expect(group.openRow?.edge == .leading)
    }

    @Test func closeClosesTheOpenRow() {
        let group = SwipeGroup()
        group.open(7, edge: .trailing)
        group.close()
        #expect(!group.isAnyRowOpen)
    }

    @Test func swipingAnotherRowClosesTheOpenOne() {
        let group = SwipeGroup()
        group.rowDidOpen(AnyHashable(1), edge: .trailing)
        group.rowWillBeginSwiping(AnyHashable(2))
        #expect(group.openRow == nil)
    }

    @Test func swipingTheOpenRowKeepsItOpen() {
        let group = SwipeGroup()
        group.rowDidOpen(AnyHashable(1), edge: .trailing)
        group.rowWillBeginSwiping(AnyHashable(1))
        #expect(group.isOpen(1))
    }

    @Test func onlyTheOpenRowCanReportClosing() {
        let group = SwipeGroup()
        group.rowDidOpen(AnyHashable("a"), edge: .leading)
        group.rowDidClose(AnyHashable("b"))
        #expect(group.isOpen("a"))
        group.rowDidClose(AnyHashable("a"))
        #expect(!group.isAnyRowOpen)
    }
}

@Suite("Actions and options")
struct SwipeActionBuilderTests {
    private func build(@SwipeActionBuilder _ actions: () -> [SwipeAction]) -> [SwipeAction] {
        actions()
    }

    @Test func buildsAListWithConditionsAndLoops() {
        let showArchive = false
        let flags = ["Red", "Blue"]
        let actions = build {
            SwipeAction("Delete", systemImage: "trash", role: .destructive) {}
            if showArchive {
                SwipeAction("Archive") {}
            } else {
                SwipeAction("Mute", systemImage: "bell.slash") {}
            }
            for flag in flags {
                SwipeAction(flag) {}
            }
        }
        #expect(actions.count == 4)
        #expect(actions[0].role == .destructive)
        #expect(actions[1].systemImage == "bell.slash")
        #expect(actions[3].systemImage == nil)
    }

    @Test func anEmptyBuilderHasNoActions() {
        let none = build {}
        #expect(none.isEmpty)
    }

    @Test func destructiveActionsAreRedByDefault() {
        let delete = SwipeAction("Delete", role: .destructive) {}
        let pin = SwipeAction("Pin") {}
        let flag = SwipeAction("Flag", tint: .orange) {}
        #expect(delete.tint == .red)
        #expect(pin.tint == .gray)
        #expect(flag.tint == .orange)
    }

    @Test func optionsDefaults() {
        let options = SwipeOptions()
        #expect(options.style == .reveal)
        #expect(options.fullSwipeEdges == .all)
        #expect(options.fullSwipeThreshold == 0.6)
        #expect(options.rubberBanding)
        #expect(options.hapticsEnabled)
        #expect(SwipeButtonShape.rectangle.spacing == 0)
        #expect(SwipeButtonShape.rounded(cornerRadius: 12, spacing: 6).spacing == 6)
        #expect(SwipeOptions.cards.cornerRadius > 0)
    }
}
