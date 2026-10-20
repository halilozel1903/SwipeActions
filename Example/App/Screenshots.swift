import Foundation
import SwiftUI

/// Scenes used by CI to capture the README screenshots on an iPhone.
/// Launch with `-screenshot <scene>`; normal launches are unaffected.
///
/// Every scene shows the bundled demo data. Rows are opened through the same `SwipeGroup.open`
/// call an app would use, and the full swipe is frozen with `swipeDebugProgress`, so each capture
/// is the same on every run.
enum ScreenshotScene: String {
    /// The inbox cards with the trailing actions of the second message open.
    case trailing
    /// The inbox cards with the leading actions of the first message open.
    case leading
    /// The inbox cards in the middle of a full swipe on the third message, with Delete expanded.
    case fullswipe
    /// The task list cards with the trailing actions of one task open.
    case cards

    static var current: ScreenshotScene? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-screenshot"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return ScreenshotScene(rawValue: arguments[index + 1])
    }

    /// The tab the scene opens.
    var tab: DemoTab {
        self == .cards ? .tasks : .inbox
    }

    /// The message the full swipe scene freezes.
    static let fullSwipeMailID = 3
    /// How far the full swipe scene is frozen, as a fraction of the card width: past the full
    /// swipe distance (three 78 pt buttons plus half a button, about 74 % of a 370 pt card), so
    /// Delete is expanded.
    static let fullSwipeProgress = 0.82
}

extension View {
    /// Tells scripts/screenshots.sh that the scene is on screen by writing `tmp/screenshot-ready`
    /// into the app container, once the rows have opened and settled.
    func signalsScreenshotReady(_ scene: ScreenshotScene?) -> some View {
        task {
            guard let scene else { return }
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            let marker = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("screenshot-ready")
            try? scene.rawValue.write(to: marker, atomically: true, encoding: .utf8)
        }
    }
}
