import SwiftUI
import SwiftData
import PhotosUI
import UIKit

// MARK: - Shared components

struct SurfaceCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(OnyxDesign.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(OnyxDesign.hairline, lineWidth: 1))
    }
}

struct ScreenTitle: View {
    let title: String
    var subtitle: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 28, weight: .semibold)).tracking(-0.4)
            Text(subtitle).font(.subheadline).foregroundStyle(OnyxDesign.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The small uppercase label used beside section titles, so counts and headings
/// stay on one typographic scale across screens.
struct OnyxSectionHeader: View {
    let title: String
    var meta: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.headline)
            Spacer(minLength: 8)
            if let meta {
                Text(meta.uppercased())
                    .font(.caption2.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(OnyxDesign.secondary)
            }
        }
    }
}

/// The ONYX mark. The asset catalog carries the ink version and a dark-mode
/// variant, so the ring and sparkle invert with the rest of the interface.
struct OnyxMark: View {
    var size: CGFloat = 24

    var body: some View {
        Image("OnyxMark")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct BuddyAvatar: View {
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(OnyxDesign.card)
            Circle().stroke(OnyxDesign.hairline, lineWidth: 1)
            OnyxMark(size: size * 0.66)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

/// One message bubble for both the text chat and the voice transcript.
struct MessageBubble: View {
    let text: String
    let isUser: Bool
    var timestamp: Date? = nil

    var body: some View {
        HStack(alignment: .bottom, spacing: 9) {
            if isUser { Spacer(minLength: 46) } else { BuddyAvatar(size: 26) }
            VStack(alignment: .leading, spacing: 7) {
                Text(.init(text))
                    .foregroundStyle(isUser ? OnyxDesign.onInk : OnyxDesign.ink)
                    .textSelection(.enabled)
                if let timestamp {
                    Text(timestamp.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(isUser ? OnyxDesign.onInk.opacity(0.6) : OnyxDesign.secondary)
                }
            }
            .font(.body)
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .background(isUser ? OnyxDesign.ink : OnyxDesign.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isUser ? Color.clear : OnyxDesign.hairline, lineWidth: 1)
            )
            if !isUser { Spacer(minLength: 20) }
        }
    }
}

struct NoticeCard: View {
    var icon: String = "exclamationmark.circle"
    let message: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.footnote)
                .foregroundStyle(OnyxDesign.secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(OnyxDesign.ink)
                if let detail {
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(OnyxDesign.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(13)
        .background(OnyxDesign.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(OnyxDesign.hairline, lineWidth: 1))
    }
}

struct ThinkingIndicator: View {
    let label: String

    var body: some View {
        HStack(spacing: 9) {
            BuddyAvatar(size: 24)
            HStack(spacing: 8) {
                ProgressView().controlSize(.mini).tint(OnyxDesign.secondary)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(OnyxDesign.secondary)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 9)
            .background(OnyxDesign.card, in: Capsule())
            .overlay(Capsule().stroke(OnyxDesign.hairline, lineWidth: 1))
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Today

struct TodayView: View {
    @Query(sort: \OnyxEvent.startDate) private var events: [OnyxEvent]
    @Query(sort: \OnyxTask.dueDate) private var tasks: [OnyxTask]
    @Query private var buddies: [BuddyProfile]
    @AppStorage("onyx.signedInName") private var userName = "Alex"
    @State private var add = false

    private var todays: [OnyxEvent] {
        events.filter { Calendar.current.isDateInToday($0.startDate) }
    }

    private var attention: [OnyxTask] {
        tasks.filter { !$0.isCompleted && ($0.dueDate.map { Calendar.current.isDateInToday($0) || $0 < .now } ?? true) }
    }

    private var buddyName: String {
        let name = buddies.first?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Nova" : name
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        return hour < 12 ? "Good morning" : hour < 17 ? "Good afternoon" : "Good evening"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    NavigationLink { BuddyView() } label: { buddyCard }
                        .buttonStyle(PressableCardStyle())
                    eventsSection
                    attentionSection
                    briefingCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 30)
            }
            .background(OnyxDesign.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { add = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(OnyxDesign.ink)
                            .frame(width: 36, height: 36)
                            .background(OnyxDesign.surface, in: Circle())
                            .overlay(Circle().stroke(OnyxDesign.hairline, lineWidth: 1))
                    }
                    .accessibilityLabel("Quick add")
                }
            }
            .sheet(isPresented: $add) { AddSheet(kind: .choice) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("\(greeting), \(userName.isEmpty ? "friend" : userName).")
                .font(.system(size: 30, weight: .semibold))
                .tracking(-0.5)
                .fixedSize(horizontal: false, vertical: true)
            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.subheadline)
                .foregroundStyle(OnyxDesign.secondary)
        }
    }

    private var buddyCard: some View {
        SurfaceCard {
            HStack(spacing: 14) {
                BuddyAvatar(size: 52)
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(buddyName) is here for you")
                        .font(.headline)
                        .foregroundStyle(OnyxDesign.ink)
                    Text(todays.isEmpty
                         ? "A little space to focus. What would make today feel good?"
                         : "You have \(todays.count) \(todays.count == 1 ? "thing" : "things") on today. Let's make room for what matters.")
                        .font(.subheadline)
                        .foregroundStyle(OnyxDesign.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(OnyxDesign.secondary)
            }
        }
    }

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnyxSectionHeader(title: "Today", meta: "\(todays.count) \(todays.count == 1 ? "event" : "events")")
            if todays.isEmpty {
                EmptyCard(icon: "sun.horizon", title: "A clear day", note: "Add something you want to remember.")
            } else {
                ForEach(todays) { EventRow(event: $0) }
            }
        }
    }

    private var attentionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnyxSectionHeader(title: "Needs your attention")
            if attention.isEmpty {
                EmptyCard(icon: "checkmark.circle", title: "You're all caught up", note: "Your open tasks will show up here.")
            } else {
                ForEach(attention.prefix(3)) { TaskRow(task: $0, interactive: true) }
            }
        }
    }

    private var briefingCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 9) {
                Label("YOUR BRIEFING", systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(OnyxDesign.secondary)
                Text("Keep today intentional. Protect a little time between commitments to reset.")
                    .font(.subheadline)
                    .foregroundStyle(OnyxDesign.secondary)
            }
        }
    }
}

// MARK: - Buddy

struct BuddyView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ChatMessage.timestamp) private var messages: [ChatMessage]
    @Query private var buddies: [BuddyProfile]
    @Query(sort: \OnyxEvent.startDate) private var events: [OnyxEvent]
    @Query(sort: \OnyxTask.dueDate) private var tasks: [OnyxTask]
    @State private var draft = ""
    @State private var waiting = false
    @State private var error: String?
    @State private var conversationID = UUID()
    @State private var voiceOpen = false
    @FocusState private var inputFocused: Bool

    private static let starters = ["What do I have tomorrow?", "Help me plan my week", "What deadlines are approaching?"]

    private var history: [ChatMessage] {
        messages.filter { $0.conversationID == conversationID }
    }

    private var buddyName: String {
        let name = buddies.first?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Nova" : name
    }

    private var openTaskCount: Int { tasks.filter { !$0.isCompleted }.count }
    private var upcomingCount: Int { events.filter { $0.endDate >= .now }.count }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !waiting
    }

    private var contextLine: String {
        let eventText = "\(upcomingCount) \(upcomingCount == 1 ? "event" : "events")"
        let taskText = "\(openTaskCount) open \(openTaskCount == 1 ? "task" : "tasks")"
        return "\(buddyName) can see your calendar and tasks · \(eventText), \(taskText)"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                conversation
                composer
            }
            .background(OnyxDesign.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 9) {
                        BuddyAvatar(size: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(buddyName).font(.headline)
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(waiting ? OnyxDesign.secondary : OnyxDesign.ink.opacity(0.75))
                                    .frame(width: 5, height: 5)
                                Text(waiting ? "Thinking…" : "Ready when you are")
                                    .font(.caption2)
                                    .foregroundStyle(OnyxDesign.secondary)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { SettingsView() } label: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(OnyxDesign.ink)
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .fullScreenCover(isPresented: $voiceOpen) {
                VoiceConversationView(conversationID: conversationID)
            }
        }
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    if history.isEmpty { emptyState }
                    ForEach(history) { message in
                        ChatBubble(message: message)
                            .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                    }
                    if waiting { thinkingRow }
                    if let error { errorRow(error) }
                    Color.clear.frame(height: 1).id(ChatScrollTarget.bottom)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 18)
                .animation(.snappy(duration: 0.25), value: history.count)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: history.count) { _, _ in scroll(proxy) }
            .onChange(of: waiting) { _, _ in scroll(proxy) }
            .onChange(of: error) { _, _ in scroll(proxy) }
            .onChange(of: inputFocused) { _, focused in if focused { scroll(proxy) } }
            .onAppear { scroll(proxy, animated: false) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            BuddyAvatar(size: 76)
            VStack(spacing: 6) {
                Text("A calmer kind of getting things done.")
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text("Ask \(buddyName) about your plans, or say what's on your mind.")
                    .font(.subheadline)
                    .foregroundStyle(OnyxDesign.secondary)
                    .multilineTextAlignment(.center)
            }
            VStack(spacing: 9) {
                ForEach(Self.starters, id: \.self) { prompt in
                    Button {
                        draft = prompt
                        inputFocused = true
                    } label: {
                        Text(prompt)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(OnyxDesign.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                            .background(OnyxDesign.card, in: Capsule())
                            .overlay(Capsule().stroke(OnyxDesign.hairline, lineWidth: 1))
                    }
                    .buttonStyle(PressableCardStyle())
                }
                Button { voiceOpen = true } label: {
                    Label("Talk to \(buddyName)", systemImage: "mic.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OnyxDesign.onInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(OnyxDesign.ink, in: Capsule())
                }
                .buttonStyle(PressableCardStyle())
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28)
        .padding(.horizontal, 8)
    }

    private var thinkingRow: some View {
        ThinkingIndicator(label: "\(buddyName) is thinking…")
    }

    private func errorRow(_ message: String) -> some View {
        NoticeCard(message: message, detail: "Your message is saved in this conversation. Send again when you're ready.")
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 5) {
                Image(systemName: "lock")
                    .font(.system(size: 9, weight: .semibold))
                Text(contextLine)
                    .font(.caption2)
            }
            .foregroundStyle(OnyxDesign.secondary)

            HStack(alignment: .bottom, spacing: 10) {
                Button {
                    inputFocused = false
                    voiceOpen = true
                } label: {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(OnyxDesign.ink)
                        .frame(width: 44, height: 44)
                        .background(OnyxDesign.surface, in: Circle())
                        .overlay(Circle().stroke(OnyxDesign.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Talk to \(buddyName)")

                TextField("Message \(buddyName)…", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(OnyxDesign.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(OnyxDesign.hairline, lineWidth: 1))
                    .focused($inputFocused)

                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(OnyxDesign.onInk)
                        .frame(width: 44, height: 44)
                        .background(canSend ? OnyxDesign.ink : OnyxDesign.secondary.opacity(0.28), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .animation(.snappy(duration: 0.2), value: canSend)
                .accessibilityLabel("Send message")
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(OnyxDesign.background)
        .overlay(alignment: .top) {
            Rectangle().fill(OnyxDesign.hairline).frame(height: 1)
        }
    }

    private func send() {
        let content = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty, !waiting else { return }
        draft = ""
        waiting = true
        error = nil
        Task {
            do {
                _ = try await NovaChatFlow.respond(to: content, conversationID: conversationID, in: context)
            } catch {
                self.error = NovaChatFlow.message(for: error)
            }
            waiting = false
        }
    }

    private func scroll(_ proxy: ScrollViewProxy, animated: Bool = true) {
        let action = { proxy.scrollTo(ChatScrollTarget.bottom, anchor: .bottom) }
        if animated {
            withAnimation(.easeOut(duration: 0.22)) { action() }
        } else {
            action()
        }
    }
}

private enum ChatScrollTarget {
    static let bottom = "buddy-bottom"
}

struct ChatBubble: View {
    let message: ChatMessage

    var body: some View {
        MessageBubble(
            text: message.content,
            isUser: message.role == "user",
            timestamp: message.timestamp
        )
    }
}

// MARK: - Planner

struct PlannerView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \OnyxTask.dueDate) private var tasks: [OnyxTask]
    @State private var filter = "Open"
    @State private var add = false

    private let filters = ["Open", "Today", "Completed"]

    private var shown: [OnyxTask] {
        tasks.filter {
            if filter == "Completed" { return $0.isCompleted }
            if filter == "Today" { return !$0.isCompleted && ($0.dueDate.map { Calendar.current.isDateInToday($0) } ?? false) }
            return !$0.isCompleted
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                ScreenTitle(title: "Planner", subtitle: "Small steps, steady momentum.")
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                filterRow
                if shown.isEmpty {
                    VStack {
                        Spacer(minLength: 20)
                        EmptyCard(
                            icon: "checklist",
                            title: filter == "Completed" ? "Nothing completed yet" : "A fresh start",
                            note: "Add a task to give your attention a direction."
                        )
                        .padding(.horizontal, 20)
                        Spacer()
                    }
                } else {
                    taskList
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(OnyxDesign.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { add = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(OnyxDesign.ink)
                    }
                    .accessibilityLabel("Add task")
                }
            }
            .sheet(isPresented: $add) { AddSheet(kind: .task) }
        }
    }

    private var filterRow: some View {
        HStack(spacing: 8) {
            ForEach(filters, id: \.self) { option in
                Button {
                    withAnimation(.snappy(duration: 0.22)) { filter = option }
                } label: {
                    Text(option)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(filter == option ? OnyxDesign.onInk : OnyxDesign.secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(filter == option ? OnyxDesign.ink : OnyxDesign.card, in: Capsule())
                        .overlay(Capsule().stroke(filter == option ? Color.clear : OnyxDesign.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(filter == option ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }

    private var taskList: some View {
        List {
            ForEach(shown) { task in
                TaskRow(task: task, interactive: true)
                    .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .onDelete { offsets in
                offsets.map { shown[$0] }.forEach { task in
                    NotificationService().cancelTask(task)
                    context.delete(task)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(.snappy(duration: 0.22), value: filter)
    }
}

// MARK: - Calendar

struct CalendarView: View {
    @Query(sort: \OnyxEvent.startDate) private var events: [OnyxEvent]
    @Query(sort: \OnyxTask.dueDate) private var tasks: [OnyxTask]
    @Query private var buddies: [BuddyProfile]
    @State private var month = Calendar.current.startOfMonth(for: .now)
    @State private var selected = Calendar.current.startOfDay(for: .now)
    @State private var add = false

    private var days: [Date] {
        guard let first = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: month)) else { return [] }
        let offset = (Calendar.current.component(.weekday, from: first) - Calendar.current.firstWeekday + 7) % 7
        let start = Calendar.current.date(byAdding: .day, value: -offset, to: first) ?? first
        return (0..<42).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: start) }
    }

    private var selectedEvents: [OnyxEvent] {
        events.filter { Calendar.current.isDate($0.startDate, inSameDayAs: selected) }
    }

    private var weekdayLabels: [String] {
        let symbols = Calendar.current.veryShortWeekdaySymbols
        let start = max(0, Calendar.current.firstWeekday - 1)
        return Array(symbols[start...] + symbols[..<start])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    ScreenTitle(title: "Calendar", subtitle: "Your time, at a glance.")
                    monthCard
                    agenda
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
            .background(OnyxDesign.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { goToToday() } label: {
                        Text("Today")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(OnyxDesign.ink)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .background(OnyxDesign.surface, in: Capsule())
                            .overlay(Capsule().stroke(OnyxDesign.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Go to today")
                }
            }
            .sheet(isPresented: $add) { AddSheet(kind: .event, initialDate: selected) }
            .task {
                await NotificationService().sync(
                    events: events,
                    tasks: tasks,
                    buddyName: buddies.first?.name ?? "ONYX"
                )
            }
        }
    }

    private var monthCard: some View {
        SurfaceCard {
            VStack(spacing: 16) {
                HStack {
                    Button { shiftMonth(-1) } label: { monthChevron("chevron.left") }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Previous month")
                    Spacer()
                    Text(month.formatted(.dateTime.month(.wide).year()))
                        .font(.headline)
                    Spacer()
                    Button { shiftMonth(1) } label: { monthChevron("chevron.right") }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Next month")
                }
                HStack(spacing: 0) {
                    ForEach(weekdayLabels, id: \.self) { label in
                        Text(label)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(OnyxDesign.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                    ForEach(days, id: \.self) { day in
                        dayCell(day)
                    }
                }
            }
        }
    }

    private func monthChevron(_ name: String) -> some View {
        Image(systemName: name)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(OnyxDesign.ink)
            .frame(width: 36, height: 36)
            .background(OnyxDesign.surface, in: Circle())
            .overlay(Circle().stroke(OnyxDesign.hairline, lineWidth: 1))
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = Calendar.current.isDate(day, inSameDayAs: selected)
        let inMonth = Calendar.current.isDate(day, equalTo: month, toGranularity: .month)
        let hasEvents = events.contains { Calendar.current.isDate($0.startDate, inSameDayAs: day) }
        return Button {
            withAnimation(.snappy(duration: 0.2)) {
                selected = Calendar.current.startOfDay(for: day)
            }
        } label: {
            VStack(spacing: 3) {
                Text(day.formatted(.dateTime.day()))
                    .font(.subheadline.weight(isSelected ? .bold : .regular))
                    .monospacedDigit()
                Circle()
                    .fill(hasEvents ? (isSelected ? OnyxDesign.onInk : OnyxDesign.ink) : .clear)
                    .frame(width: 4, height: 4)
            }
            .foregroundStyle(isSelected ? OnyxDesign.onInk : (inMonth ? OnyxDesign.ink : OnyxDesign.secondary.opacity(0.5)))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isSelected ? OnyxDesign.ink : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(hasEvents ? "Has events" : "No events")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var agenda: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(selected.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(.headline)
                Spacer()
                Button { add = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(OnyxDesign.ink)
                        .frame(width: 34, height: 34)
                        .background(OnyxDesign.surface, in: Circle())
                        .overlay(Circle().stroke(OnyxDesign.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add event on this day")
            }
            if selectedEvents.isEmpty {
                EmptyCard(icon: "calendar.badge.clock", title: "Nothing planned", note: "Add an event when you're ready.")
            } else {
                ForEach(selectedEvents) { EventRow(event: $0) }
            }
        }
    }

    private func shiftMonth(_ delta: Int) {
        withAnimation(.snappy(duration: 0.24)) {
            month = Calendar.current.date(byAdding: .month, value: delta, to: month) ?? month
        }
    }

    private func goToToday() {
        withAnimation(.snappy(duration: 0.24)) {
            selected = Calendar.current.startOfDay(for: .now)
            month = Calendar.current.startOfMonth(for: .now)
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @Query private var buddies: [BuddyProfile]
    @AppStorage("onyx.demo.signedIn") private var signedIn = true
    @AppStorage("onyx.signedInName") private var signedInName = "Alex"
    @AppStorage("onyx.profilePhoto") private var profilePhoto = ""
    @AppStorage("onyx.appearance.dark") private var darkMode = false
    @AppStorage(VoiceSettings.autoSpeakKey) private var autoSpeak = true
    @ObservedObject private var tts = TTSManager.shared
    @State private var notificationStatus = ""
    @State private var photoSelection: PhotosPickerItem?
    @State private var accountOpen = false
    @State private var buddyOpen = false
    @State private var notificationsOpen = false
    @State private var preferencesOpen = false
    @State private var voiceOpen = false

    private var buddyName: String {
        let name = buddies.first?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Nova" : name
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenTitle(title: "Your space", subtitle: "A few thoughtful settings, all in one place.")
                    profileCard
                    darkModeCard
                    voiceCard
                    sectionCard("ACCOUNT", subtitle: "Your personal details", icon: "person.crop.circle", expanded: $accountOpen) {
                        VStack(spacing: 12) {
                            TextField("Your name", text: $signedInName)
                                .textContentType(.name)
                                .padding(13)
                                .background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                            TextField("Email address", text: Binding(
                                get: { profiles.first?.email ?? "" },
                                set: { profile().email = $0 }
                            ))
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .padding(13)
                            .background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    sectionCard("YOUR BUDDY", subtitle: "Make \(buddyName) feel more like your kind of support", icon: "sparkles", expanded: $buddyOpen) {
                        VStack(spacing: 12) {
                            settingField("Buddy name", value: Binding(get: { buddies.first?.name ?? "Nova" }, set: { buddy().name = $0 }))
                            settingField("Personality", value: Binding(get: { buddies.first?.personality ?? "Warm and thoughtful" }, set: { buddy().personality = $0 }))
                            settingField("Communication style", value: Binding(get: { buddies.first?.communicationStyle ?? "Clear and encouraging" }, set: { buddy().communicationStyle = $0 }))
                            TextField("Personal instructions", text: Binding(
                                get: { buddies.first?.customInstructions ?? "" },
                                set: { buddy().customInstructions = $0 }
                            ), axis: .vertical)
                            .lineLimit(2...5)
                            .padding(13)
                            .background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    sectionCard("NOTIFICATIONS", subtitle: "Choose when ONYX can nudge you", icon: "bell", expanded: $notificationsOpen) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Allow notifications", isOn: Binding(
                                get: { profiles.first?.notificationsEnabled ?? true },
                                set: { profile().notificationsEnabled = $0 }
                            ))
                            .tint(OnyxDesign.accent)
                            NavigationLink { QuietHoursView() } label: {
                                Label("Quiet hours", systemImage: "moon.zzz")
                                    .foregroundStyle(OnyxDesign.ink)
                            }
                            Button("Send a test notification") {
                                Task {
                                    do {
                                        try await NotificationService().scheduleTest()
                                        notificationStatus = "A test alert is on its way."
                                    } catch {
                                        notificationStatus = "Enable ONYX notifications in iOS Settings and try again."
                                    }
                                }
                            }
                            .foregroundStyle(OnyxDesign.ink)
                            if !notificationStatus.isEmpty {
                                Text(notificationStatus)
                                    .font(.caption)
                                    .foregroundStyle(OnyxDesign.secondary)
                            }
                        }
                    }
                    sectionCard("PREFERENCES", subtitle: "Keep the app feeling comfortable", icon: "slider.horizontal.3", expanded: $preferencesOpen) {
                        VStack(spacing: 12) {
                            LabeledContent("Week starts", value: Calendar.current.firstWeekday == 2 ? "Monday" : "Sunday")
                            LabeledContent("Time zone", value: TimeZone.current.abbreviation() ?? "Local")
                            LabeledContent("Assistant model", value: Secrets.groqModel)
                        }
                    }
                    logOutButton
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(OnyxDesign.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: photoSelection) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) {
                        profilePhoto = data.base64EncodedString()
                    }
                }
            }
        }
    }

    private var profileCard: some View {
        SurfaceCard {
            HStack(spacing: 15) {
                PhotosPicker(selection: $photoSelection, matching: .images) {
                    profileAvatar
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Choose profile photo")
                VStack(alignment: .leading, spacing: 4) {
                    Text(signedInName.isEmpty ? "Your profile" : signedInName)
                        .font(.title3.bold())
                    Text("ONYX demo account")
                        .font(.subheadline)
                        .foregroundStyle(OnyxDesign.secondary)
                    Text("Edit profile photo")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OnyxDesign.secondary)
                }
                Spacer()
            }
        }
    }

    private var darkModeCard: some View {
        SurfaceCard {
            Toggle(isOn: $darkMode) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Dark mode").font(.subheadline.weight(.semibold))
                    Text("Monochrome either way, just after dark.").font(.caption).foregroundStyle(OnyxDesign.secondary)
                }
            }
            .tint(OnyxDesign.accent)
            .accessibilityLabel("Dark mode")
        }
    }

    private var voiceCard: some View {
        sectionCard("VOICE", subtitle: "How \(buddyName) sounds out loud", icon: "waveform", expanded: $voiceOpen) {
            VStack(alignment: .leading, spacing: 14) {
                Toggle(isOn: $autoSpeak) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Speak replies in voice mode").font(.subheadline.weight(.semibold))
                        Text("\(buddyName) reads each answer aloud after a voice request.").font(.caption).foregroundStyle(OnyxDesign.secondary)
                    }
                }
                .tint(OnyxDesign.accent)
                NavigationLink { VoiceStudioView() } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Voice studio")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(OnyxDesign.ink)
                            Text(voiceSummary)
                                .font(.caption)
                                .foregroundStyle(OnyxDesign.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(OnyxDesign.secondary)
                    }
                    .padding(13)
                    .background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(PressableCardStyle())
            }
        }
    }

    /// One line that tells the person which engine and voice is active, and
    /// whether Kokoro still needs its one-time model download.
    private var voiceSummary: String {
        if tts.engineKind == .apple {
            return "Apple · \(tts.activeVoiceDescription). Choose the pace and hear a sample."
        }
        if case .installed = tts.modelStatus {
            return "Kokoro · \(tts.activeVoiceDescription). Choose voices, speed and hear a sample."
        }
        return "Kokoro · model not installed. Install it to speak offline."
    }

    private var logOutButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.35)) { signedIn = false }
        } label: {
            Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(OnyxDesign.secondary)
                .frame(maxWidth: .infinity)
                .padding(15)
                .background(OnyxDesign.surface, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var profileAvatar: some View {
        if let data = Data(base64Encoded: profilePhoto), let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 68, height: 68)
                .clipShape(Circle())
        } else {
            Text(String(signedInName.prefix(1)).uppercased())
                .font(.title.bold())
                .foregroundStyle(OnyxDesign.ink)
                .frame(width: 68, height: 68)
                .background(OnyxDesign.fill, in: Circle())
        }
    }

    private func sectionCard<Content: View>(_ title: String, subtitle: String, icon: String, expanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) -> some View {
        SurfaceCard {
            DisclosureGroup(isExpanded: expanded) {
                content().padding(.top, 14)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.headline)
                        .foregroundStyle(OnyxDesign.ink)
                        .frame(width: 40, height: 40)
                        .background(OnyxDesign.fill.opacity(0.65), in: RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.caption.bold()).tracking(0.7)
                        Text(subtitle).font(.caption).foregroundStyle(OnyxDesign.secondary)
                    }
                }
            }
            .tint(OnyxDesign.ink)
        }
    }

    private func settingField(_ title: String, value: Binding<String>) -> some View {
        TextField(title, text: value)
            .padding(13)
            .background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    private func profile() -> UserProfile {
        if let profile = profiles.first { return profile }
        let profile = UserProfile(name: signedInName)
        context.insert(profile)
        return profile
    }

    private func buddy() -> BuddyProfile {
        if let buddy = buddies.first { return buddy }
        let buddy = BuddyProfile()
        context.insert(buddy)
        return buddy
    }
}

struct QuietHoursView: View {
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context

    var body: some View {
        Form {
            DatePicker("Quiet hours begin", selection: Binding(
                get: { Calendar.current.date(from: DateComponents(hour: profiles.first?.quietStartHour ?? 22)) ?? .now },
                set: { update(start: Calendar.current.component(.hour, from: $0)) }
            ), displayedComponents: .hourAndMinute)
            DatePicker("Quiet hours end", selection: Binding(
                get: { Calendar.current.date(from: DateComponents(hour: profiles.first?.quietEndHour ?? 8)) ?? .now },
                set: { update(end: Calendar.current.component(.hour, from: $0)) }
            ), displayedComponents: .hourAndMinute)
        }
        .navigationTitle("Quiet hours")
    }

    private func update(start: Int? = nil, end: Int? = nil) {
        let profile = profiles.first ?? UserProfile()
        if profiles.isEmpty { context.insert(profile) }
        if let start { profile.quietStartHour = start }
        if let end { profile.quietEndHour = end }
    }
}

struct PrivacyView: View {
    var body: some View {
        List {
            Label("Your schedule stays on this device", systemImage: "lock.shield")
            Text("ONYX stores data locally with SwiftData. Remote sync and memory controls are future work.")
                .foregroundStyle(OnyxDesign.secondary)
        }
        .scrollContentBackground(.hidden)
        .background(OnyxDesign.background)
        .navigationTitle("Memory & data")
    }
}

// MARK: - Quick add

struct AddSheet: View {
    enum Kind: String, Identifiable {
        case choice, task, event
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let kind: Kind
    var initialDate: Date = .now

    @State private var child: Kind?
    @State private var title = ""
    @State private var detail = ""
    @State private var date = Date.now
    @State private var category: EventCategory = .personal
    @State private var priority: TaskPriority = .medium

    private var active: Kind { child ?? kind }

    var body: some View {
        NavigationStack {
            Form {
                if active == .choice {
                    Section {
                        Button { child = .task } label: { Label("Create a task", systemImage: "checklist") }
                        Button { child = .event } label: { Label("Create an event", systemImage: "calendar.badge.plus") }
                    }
                } else {
                    Section("DETAILS") {
                        TextField("Title", text: $title)
                        TextField("Description", text: $detail, axis: .vertical)
                    }
                    Section("WHEN") {
                        DatePicker(active == .event ? "Starts" : "Due date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    }
                    if active == .event {
                        Section("CATEGORY") {
                            Picker("Category", selection: $category) {
                                ForEach(EventCategory.allCases) { Text($0.rawValue).tag($0) }
                            }
                        }
                    } else {
                        Section("PRIORITY") {
                            Picker("Priority", selection: $priority) {
                                ForEach(TaskPriority.allCases) { Text($0.rawValue).tag($0) }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(OnyxDesign.background)
            .navigationTitle(active == .task ? "New task" : active == .event ? "New event" : "Quick add")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(active == .choice ? "Close" : "Cancel") {
                        if kind == .choice && child != nil { child = nil } else { dismiss() }
                    }
                }
                if active != .choice {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { save() }
                            .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { date = initialDate }
    }

    private func save() {
        if active == .task {
            let task = OnyxTask(title: title, detail: detail, dueDate: date, priority: priority)
            context.insert(task)
            dismiss()
            Task { try? await NotificationService().scheduleTask(task) }
        } else {
            let event = OnyxEvent(title: title, detail: detail, startDate: date, category: category)
            context.insert(event)
            dismiss()
            Task { try? await NotificationService().scheduleEvent(event) }
        }
    }
}

// MARK: - Rows

struct EventRow: View {
    let event: OnyxEvent

    var body: some View {
        SurfaceCard {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(OnyxDesign.ink)
                    .frame(width: 3, height: 40)
                VStack(alignment: .leading, spacing: 5) {
                    Text(event.title)
                        .font(.subheadline.weight(.semibold))
                    Label(event.category.rawValue, systemImage: event.category.icon)
                        .font(.caption)
                        .foregroundStyle(OnyxDesign.secondary)
                }
                Spacer(minLength: 6)
                Text(event.isAllDay ? "All day" : event.startDate.formatted(date: .omitted, time: .shortened))
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(OnyxDesign.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct TaskRow: View {
    @Query private var buddies: [BuddyProfile]
    let task: OnyxTask
    var interactive = false

    var body: some View {
        SurfaceCard {
            HStack(spacing: 12) {
                Button { toggle() } label: {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(task.isCompleted ? OnyxDesign.ink : OnyxDesign.secondary)
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(!interactive)
                .accessibilityLabel(task.isCompleted ? "Mark incomplete" : "Mark complete")
                .accessibilityValue(task.title)

                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.subheadline.weight(.semibold))
                        .strikethrough(task.isCompleted)
                        .foregroundStyle(task.isCompleted ? OnyxDesign.secondary : OnyxDesign.ink)
                    HStack(spacing: 6) {
                        Text(task.category)
                        if let due = task.dueDate {
                            Text("·")
                            Text(due.formatted(.dateTime.month(.abbreviated).day()))
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(OnyxDesign.secondary)
                }
                Spacer(minLength: 6)
                Text(task.priority.rawValue.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(task.priority == .high ? OnyxDesign.onInk : OnyxDesign.secondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(task.priority == .high ? OnyxDesign.ink : OnyxDesign.surface, in: Capsule())
            }
        }
        .animation(.snappy(duration: 0.2), value: task.isCompleted)
    }

    private func toggle() {
        guard interactive else { return }
        task.isCompleted.toggle()
        task.completedAt = task.isCompleted ? .now : nil
        Task {
            try? await NotificationService().scheduleTask(task, buddyName: buddies.first?.name ?? "ONYX")
        }
    }
}

struct EmptyCard: View {
    let icon: String
    let title: String
    let note: String

    var body: some View {
        SurfaceCard {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(OnyxDesign.ink)
                    .frame(width: 38, height: 38)
                    .background(OnyxDesign.fill, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(note).font(.caption).foregroundStyle(OnyxDesign.secondary)
                }
            }
        }
    }
}

extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: date)) ?? date
    }
}
