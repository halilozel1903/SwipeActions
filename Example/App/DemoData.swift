import Observation
import SwiftUI

// Everything in this file is made-up demo data: generic senders, subjects and tasks written for
// the example app. None of it comes from a real mailbox or a real service.

/// A demo message in the inbox.
struct DemoMail: Identifiable, Hashable {
    let id: Int
    var sender: String
    var subject: String
    var preview: String
    var time: String
    var symbol: String
    var color: Color
    var isUnread: Bool
    var isFlagged = false
    var isPinned = false
}

/// A demo task in the task list.
struct DemoTask: Identifiable, Hashable {
    enum Section: String, CaseIterable {
        case today = "Today"
        case upcoming = "Upcoming"
    }

    let id: Int
    var title: String
    var note: String
    var section: Section
    var isDone = false
    var isFlagged = false
}

/// The demo inbox: a few sample messages that can be read, pinned, flagged, archived and deleted.
@MainActor
@Observable
final class DemoInbox {
    var mails: [DemoMail] = DemoInbox.sample
    private(set) var archivedCount = 0

    func toggleRead(_ id: DemoMail.ID) {
        update(id) { $0.isUnread.toggle() }
    }

    func togglePinned(_ id: DemoMail.ID) {
        update(id) { $0.isPinned.toggle() }
        // Pinned messages stay on top.
        mails.sort { lhs, rhs in
            lhs.isPinned != rhs.isPinned ? lhs.isPinned : lhs.id < rhs.id
        }
    }

    func toggleFlagged(_ id: DemoMail.ID) {
        update(id) { $0.isFlagged.toggle() }
    }

    func archive(_ id: DemoMail.ID) {
        mails.removeAll { $0.id == id }
        archivedCount += 1
    }

    func delete(_ id: DemoMail.ID) {
        mails.removeAll { $0.id == id }
    }

    func restore() {
        mails = DemoInbox.sample
        archivedCount = 0
    }

    private func update(_ id: DemoMail.ID, _ change: (inout DemoMail) -> Void) {
        guard let index = mails.firstIndex(where: { $0.id == id }) else { return }
        change(&mails[index])
    }

    static let sample: [DemoMail] = [
        DemoMail(
            id: 1, sender: "Product Team", subject: "Roadmap review moved to Thursday",
            preview: "We pushed the review by a day so everyone can look at the new onboarding flow first.",
            time: "9:24", symbol: "calendar", color: .indigo, isUnread: true
        ),
        DemoMail(
            id: 2, sender: "Travel Desk", subject: "Your trip itinerary is ready",
            preview: "Flights, hotel and the train to the conference are confirmed. Check-in opens tomorrow.",
            time: "8:51", symbol: "airplane", color: .teal, isUnread: true
        ),
        DemoMail(
            id: 3, sender: "Build Server", subject: "Nightly build passed",
            preview: "All 412 tests passed in 6 minutes. Two warnings are new since yesterday.",
            time: "7:02", symbol: "hammer.fill", color: .green, isUnread: false
        ),
        DemoMail(
            id: 4, sender: "Book Club", subject: "Next month's pick",
            preview: "The vote is in: a short novel about a lighthouse keeper. We meet on the 14th.",
            time: "Yesterday", symbol: "book.fill", color: .orange, isUnread: false
        ),
        DemoMail(
            id: 5, sender: "Garden Co-op", subject: "Seed swap this Saturday",
            preview: "Bring spare seeds and pots. Tomatoes and herbs went fast last time.",
            time: "Yesterday", symbol: "leaf.fill", color: .mint, isUnread: false
        ),
        DemoMail(
            id: 6, sender: "Weekly Digest", subject: "Five things worth reading",
            preview: "Design systems, a tour of Swift 6 concurrency, and why your sourdough is flat.",
            time: "Mon", symbol: "newspaper.fill", color: .pink, isUnread: false
        ),
        DemoMail(
            id: 7, sender: "Support", subject: "Your request was resolved",
            preview: "Thanks for the report. The export issue is fixed in the latest update.",
            time: "Sun", symbol: "lifepreserver.fill", color: .blue, isUnread: false
        ),
    ]
}

/// The demo task list.
@MainActor
@Observable
final class DemoTaskList {
    var tasks: [DemoTask] = DemoTaskList.sample

    func tasks(in section: DemoTask.Section) -> [DemoTask] {
        tasks.filter { $0.section == section }
    }

    func toggleDone(_ id: DemoTask.ID) {
        update(id) { $0.isDone.toggle() }
    }

    func toggleFlagged(_ id: DemoTask.ID) {
        update(id) { $0.isFlagged.toggle() }
    }

    func postpone(_ id: DemoTask.ID) {
        update(id) { $0.section = .upcoming }
    }

    func delete(_ id: DemoTask.ID) {
        tasks.removeAll { $0.id == id }
    }

    func restore() {
        tasks = DemoTaskList.sample
    }

    private func update(_ id: DemoTask.ID, _ change: (inout DemoTask) -> Void) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        change(&tasks[index])
    }

    static let sample: [DemoTask] = [
        DemoTask(id: 1, title: "Review the pull request", note: "Swipe gestures, 14 files", section: .today),
        DemoTask(id: 2, title: "Water the plants", note: "Balcony and kitchen", section: .today, isDone: true),
        DemoTask(id: 3, title: "Book a dentist appointment", note: "Before the end of the month", section: .today, isFlagged: true),
        DemoTask(id: 4, title: "Buy groceries", note: "Oats, lemons, coffee", section: .today),
        DemoTask(id: 5, title: "Plan the weekend hike", note: "Check the weather first", section: .upcoming),
        DemoTask(id: 6, title: "Renew library books", note: "Two are due Friday", section: .upcoming),
        DemoTask(id: 7, title: "Back up the laptop", note: "External drive in the drawer", section: .upcoming),
    ]
}
