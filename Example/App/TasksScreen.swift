import SwiftUI
import SwipeActions

/// A task list: each section is a card holding a plain VStack of rows with edge-to-edge buttons
/// that share the uncovered space (the expand style).
struct TasksScreen: View {
    let scene: ScreenshotScene?

    @State private var taskList = DemoTaskList()
    @State private var swipeGroup: SwipeGroup

    init(scene: ScreenshotScene?) {
        self.scene = scene
        let group = SwipeGroup()
        if scene == .cards {
            group.open(4, edge: .trailing)
        }
        _swipeGroup = State(initialValue: group)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    DemoDataBadge(text: "Demo tasks")
                    ForEach(DemoTask.Section.allCases, id: \.self) { section in
                        let tasks = taskList.tasks(in: section)
                        if !tasks.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(section.rawValue)
                                    .font(.headline)
                                    .padding(.horizontal, 4)
                                VStack(spacing: 0) {
                                    ForEach(tasks) { task in
                                        TaskRow(task: task)
                                            .swipeable(id: task.id) {
                                                SwipeAction(
                                                    task.isDone ? "Undo" : "Done",
                                                    systemImage: task.isDone ? "arrow.uturn.backward" : "checkmark",
                                                    tint: .green
                                                ) {
                                                    withAnimation { taskList.toggleDone(task.id) }
                                                }
                                            } trailing: {
                                                SwipeAction("Delete", systemImage: "trash.fill", role: .destructive) {
                                                    taskList.delete(task.id)
                                                }
                                                SwipeAction(task.isFlagged ? "Unflag" : "Flag", systemImage: "flag.fill", tint: .orange) {
                                                    withAnimation { taskList.toggleFlagged(task.id) }
                                                }
                                                if section == .today {
                                                    SwipeAction("Later", systemImage: "clock.fill", tint: .indigo) {
                                                        withAnimation { taskList.postpone(task.id) }
                                                    }
                                                }
                                            }
                                        if task.id != tasks.last?.id {
                                            Divider().padding(.leading, 52)
                                        }
                                    }
                                }
                                .background(Theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
                            }
                        }
                    }
                    if taskList.tasks.isEmpty {
                        ContentUnavailableView {
                            Label("All clear", systemImage: "checkmark.circle")
                        } actions: {
                            Button("Restore demo tasks") { withAnimation { taskList.restore() } }
                        }
                        .padding(.top, 60)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .swipeOptions(SwipeOptions(style: .expand, actionWidth: 74))
            .swipeGroup(swipeGroup)
            .background(Theme.background)
            .demoNavigationBar("Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Restore") { withAnimation { taskList.restore() } }
                }
            }
        }
    }
}

/// One task.
struct TaskRow: View {
    let task: DemoTask

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(task.isDone ? Color.green : Color.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.body)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)
                Text(task.note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if task.isFlagged {
                Image(systemName: "flag.fill")
                    .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        // The row needs its own background so the buttons behind it stay hidden until it moves.
        .background(Theme.card)
    }
}
