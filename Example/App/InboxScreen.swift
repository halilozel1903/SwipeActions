import SwiftUI
import SwipeActions

/// A mail-like inbox: cards in a LazyVStack inside a ScrollView, each with leading and trailing
/// swipe actions. One card is open at a time, and a tap anywhere closes it.
struct InboxScreen: View {
    let scene: ScreenshotScene?

    @State private var inbox = DemoInbox()
    @State private var swipeGroup: SwipeGroup
    @State private var style: SwipeRevealStyle = .reveal
    @State private var isRightToLeft = false

    init(scene: ScreenshotScene?) {
        self.scene = scene
        let group = SwipeGroup()
        switch scene {
        case .trailing: group.open(2, edge: .trailing)
        case .leading: group.open(1, edge: .leading)
        default: break
        }
        _swipeGroup = State(initialValue: group)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    DemoDataBadge(text: "Demo inbox with sample messages")
                    ForEach(inbox.mails) { mail in
                        MailCard(mail: mail)
                            .swipeable(id: mail.id) {
                                SwipeAction(
                                    mail.isUnread ? "Read" : "Unread",
                                    systemImage: mail.isUnread ? "envelope.open.fill" : "envelope.badge.fill",
                                    tint: .blue
                                ) {
                                    inbox.toggleRead(mail.id)
                                }
                                SwipeAction(mail.isPinned ? "Unpin" : "Pin", systemImage: "pin.fill", tint: .teal) {
                                    withAnimation { inbox.togglePinned(mail.id) }
                                }
                            } trailing: {
                                SwipeAction("Delete", systemImage: "trash.fill", role: .destructive) {
                                    inbox.delete(mail.id)
                                }
                                SwipeAction("Archive", systemImage: "archivebox.fill", tint: .indigo) {
                                    withAnimation { inbox.archive(mail.id) }
                                }
                                SwipeAction(mail.isFlagged ? "Unflag" : "Flag", systemImage: "flag.fill", tint: .orange) {
                                    inbox.toggleFlagged(mail.id)
                                }
                            }
                            .swipeDebugProgress(fullSwipeProgress(for: mail), edge: .trailing)
                    }
                    if inbox.mails.isEmpty {
                        ContentUnavailableView {
                            Label("Inbox zero", systemImage: "tray")
                        } actions: {
                            Button("Restore demo messages") { withAnimation { inbox.restore() } }
                        }
                        .padding(.top, 60)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .swipeOptions(SwipeOptions(
                style: style,
                buttonShape: .rounded(cornerRadius: Theme.cardRadius, spacing: 8),
                cornerRadius: Theme.cardRadius
            ))
            .swipeGroup(swipeGroup)
            .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
            .background(Theme.background)
            .demoNavigationBar("Inbox")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Reveal style", selection: $style) {
                            Text("Reveal").tag(SwipeRevealStyle.reveal)
                            Text("Drag").tag(SwipeRevealStyle.drag)
                            Text("Expand").tag(SwipeRevealStyle.expand)
                        }
                        Toggle("Right-to-left layout", isOn: $isRightToLeft)
                        Button("Restore demo messages") { withAnimation { inbox.restore() } }
                    } label: {
                        Label("Options", systemImage: "slider.horizontal.3")
                    }
                }
            }
        }
    }

    private func fullSwipeProgress(for mail: DemoMail) -> Double? {
        guard scene == .fullswipe, mail.id == ScreenshotScene.fullSwipeMailID else { return nil }
        return ScreenshotScene.fullSwipeProgress
    }
}

/// One message as a card.
struct MailCard: View {
    let mail: DemoMail

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: mail.symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(mail.color.gradient, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    if mail.isUnread {
                        Circle().fill(.blue).frame(width: 8, height: 8)
                    }
                    Text(mail.sender)
                        .font(.subheadline.weight(mail.isUnread ? .bold : .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if mail.isPinned {
                        Image(systemName: "pin.fill").font(.caption).foregroundStyle(.teal)
                    }
                    if mail.isFlagged {
                        Image(systemName: "flag.fill").font(.caption).foregroundStyle(.orange)
                    }
                    Text(mail.time)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(mail.subject)
                    .font(.subheadline.weight(mail.isUnread ? .semibold : .regular))
                    .lineLimit(1)
                Text(mail.preview)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }
}
