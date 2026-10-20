import SwiftUI

@main
struct SwipeActionsDemoApp: App {
    private let scene = ScreenshotScene.current

    var body: some Scene {
        WindowGroup {
            RootView(scene: scene)
                .tint(Theme.accent)
        }
    }
}

enum DemoTab: Hashable {
    case inbox
    case tasks
}

/// Two tabs: a mail-like inbox of cards in a LazyVStack, and a task list in plain VStacks.
struct RootView: View {
    let scene: ScreenshotScene?
    @State private var tab: DemoTab

    init(scene: ScreenshotScene?) {
        self.scene = scene
        _tab = State(initialValue: scene?.tab ?? .inbox)
    }

    var body: some View {
        TabView(selection: $tab) {
            InboxScreen(scene: scene?.tab == .inbox ? scene : nil)
                .tabItem { Label("Inbox", systemImage: "tray.fill") }
                .tag(DemoTab.inbox)
            TasksScreen(scene: scene?.tab == .tasks ? scene : nil)
                .tabItem { Label("Tasks", systemImage: "checklist") }
                .tag(DemoTab.tasks)
        }
        .signalsScreenshotReady(scene)
    }
}
