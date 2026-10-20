import Observation
import SwiftUI

/// Keeps at most one swipeable view open at a time, closes it when someone taps elsewhere, and
/// opens or closes rows from code.
///
/// ```swift
/// @State private var swipeGroup = SwipeGroup()
///
/// ScrollView {
///     LazyVStack {
///         ForEach(mails) { mail in
///             MailCard(mail)
///                 .swipeable(id: mail.id) { … } trailing: { … }
///         }
///     }
/// }
/// .swipeGroup(swipeGroup)
/// ```
@MainActor
@Observable
public final class SwipeGroup {
    /// The open row and the edge it is open on.
    public struct OpenRow: Hashable {
        public var id: AnyHashable
        public var edge: SwipeEdge
    }

    /// The row that is open now, or nil when every row is closed.
    public private(set) var openRow: OpenRow?

    public init() {}

    /// Whether any row in the group is open.
    public var isAnyRowOpen: Bool {
        openRow != nil
    }

    /// Whether the row with `id` is open.
    public func isOpen(_ id: some Hashable) -> Bool {
        openRow?.id == AnyHashable(id)
    }

    /// Opens the row with `id` on `edge` and closes any other row. The row has to be given the
    /// same id with `swipeable(id:leading:trailing:)`; a row that is not on screen yet opens when
    /// it appears.
    public func open(_ id: some Hashable, edge: SwipeEdge) {
        openRow = OpenRow(id: AnyHashable(id), edge: edge)
    }

    /// Closes the open row.
    public func close() {
        openRow = nil
    }

    // MARK: Row callbacks

    /// A row started a horizontal drag: any other open row closes.
    func rowWillBeginSwiping(_ id: AnyHashable) {
        if let openRow, openRow.id != id {
            self.openRow = nil
        }
    }

    /// A row settled open.
    func rowDidOpen(_ id: AnyHashable, edge: SwipeEdge) {
        openRow = OpenRow(id: id, edge: edge)
    }

    /// A row settled closed, or went away.
    func rowDidClose(_ id: AnyHashable) {
        if openRow?.id == id {
            openRow = nil
        }
    }
}
