import Foundation
import SwiftData

/// A user-facing failure from a Nova turn, with copy that matches the rest of the
/// app instead of raw network errors.
enum NovaChatError: LocalizedError {
    case emptyMessage
    case notConfigured
    case server(Int)
    case rateLimited(retryAfter: TimeInterval?)
    case unreadable
    case offline

    var errorDescription: String? {
        switch self {
        case .emptyMessage:
            return "Type a message first."
        case .notConfigured:
            return "Chat isn't configured in this build."
        case .server(let status):
            return "The assistant returned an error (\(status)). Please try again."
        case .rateLimited(let retryAfter):
            return Self.rateLimitMessage(retryAfter: retryAfter)
        case .unreadable:
            return "ONYX couldn't read the response. Please try again."
        case .offline:
            return "Couldn't reach the assistant. Check your connection and try again."
        }
    }

    static func from(_ error: Error) -> NovaChatError {
        if let error = error as? NovaChatError { return error }
        if let error = error as? AIServiceError {
            switch error {
            case .server(let status):
                return status == 429 ? .rateLimited(retryAfter: nil) : .server(status)
            case .rateLimited(let retryAfter):
                return .rateLimited(retryAfter: retryAfter)
            case .unavailable: return .notConfigured
            case .invalidURL, .badResponse: return .unreadable
            }
        }
        if error is DecodingError { return .unreadable }
        return .offline
    }

    private static func rateLimitMessage(retryAfter: TimeInterval?) -> String {
        guard let retryAfter, retryAfter > 0 else {
            return "Nova has hit the assistant's rate limit. Give it a moment and try again."
        }
        let wait: String
        if retryAfter < 1 {
            wait = "a moment"
        } else if retryAfter < 60 {
            wait = "about \(Int(ceil(retryAfter))) seconds"
        } else {
            let minutes = Int(ceil(retryAfter / 60))
            wait = "about \(minutes) minute\(minutes == 1 ? "" : "s")"
        }
        return "Nova has hit the assistant's rate limit. Try again in \(wait)."
    }
}

/// The single conversation turn used by both the Buddy chat and the voice screen.
///
/// It owns everything that must stay consistent between the two interfaces:
/// persisting the user's message, building the schedule context, calling the
/// existing `AIService`, validating tool calls through `ToolExecutor`, scheduling
/// notifications, and composing the reply string that is both shown and spoken.
@MainActor
enum NovaChatFlow {
    struct Reply {
        let text: String
    }

    static func respond(
        to rawText: String,
        conversationID: UUID,
        spoken: Bool = false,
        in context: ModelContext,
        service: AIService? = nil
    ) async throws -> Reply {
        let content = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { throw NovaChatError.emptyMessage }
        guard Secrets.isChatConfigured else { throw NovaChatError.notConfigured }

        context.insert(ChatMessage(content, role: "user", conversationID: conversationID))
        try? context.save()

        let buddy = (try? context.fetch(FetchDescriptor<BuddyProfile>()))?.first
        let request = AIChatRequest(
            conversationID: conversationID,
            messages: history(for: conversationID, in: context),
            buddy: BuddyConfiguration(
                name: buddy?.name ?? "Nova",
                personality: buddy?.personality ?? "Warm and thoughtful",
                communicationStyle: buddy?.communicationStyle ?? "Clear and encouraging",
                customInstructions: buddy?.customInstructions ?? ""
            ),
            context: scheduleContext(in: context),
            spoken: spoken ? true : nil
        )

        let client = service ?? GroqAIService(apiKey: Secrets.groqAPIKey, model: Secrets.groqModel)
        let response: AIChatResponse
        do {
            response = try await client.send(request)
        } catch {
            throw NovaChatError.from(error)
        }

        let actions = response.actions ?? []

        // A deterministic safety net for the one ambiguity the model can get
        // wrong: "sometime / soon / later" with no concrete day. If it tries to
        // write anyway, ask instead of silently guessing a date.
        let timingActions = ["create_event", "create_task", "update_event"]
        if hasVagueTiming(content), actions.contains(where: { timingActions.contains($0.name) }) {
            let question = actions.contains(where: { $0.name == "update_event" })
                ? "Which day and time should I move it to?"
                : "I can add that — which day and time should I use?"
            context.insert(ChatMessage(question, role: "assistant", conversationID: conversationID))
            try? context.save()
            return Reply(text: question)
        }

        var confirmations: [String] = []
        var clarifications: [String] = []
        var failures = 0
        let executor = ToolExecutor()

        for action in actions {
            guard let outcome = executor.execute(action, in: context) else {
                failures += 1
                continue
            }
            switch outcome.kind {
            case .completed:
                confirmations.append(outcome.summary)
                if let event = outcome.event {
                    try? await NotificationService().scheduleEvent(event)
                }
                if let task = outcome.task {
                    try? await NotificationService().scheduleTask(task)
                }
                if let identifier = outcome.cancelledNotification {
                    NotificationService().cancel(identifier: identifier)
                }
            case .clarification:
                clarifications.append(outcome.summary)
            }
        }

        let text = composedReply(
            response.message,
            confirmations: confirmations,
            clarifications: clarifications,
            failed: failures
        )
        context.insert(ChatMessage(text, role: "assistant", conversationID: conversationID))
        try? context.save()
        return Reply(text: text)
    }

    /// Maps any failure onto the copy the chat and voice screens show.
    static func message(for error: Error) -> String {
        NovaChatError.from(error).errorDescription ?? "Something went wrong. Please try again."
    }

    // MARK: - Private

    private static let vagueTimingWords = [
        "sometime", "some time", "someday", "some day", "at some point", "soon", "later",
        "this week", "next week", "this weekend", "next weekend", "this month", "next month",
        "in a bit", "in a while", "whenever"
    ]

    private static let dayAnchorWords = [
        "today", "tomorrow", "tonight", "this morning", "this afternoon", "this evening",
        "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"
    ]

    private static let monthPattern = "january|february|march|april|may|june|july|august|september|october|november|december"

    /// True only when the request asks for a vague time and names no day-level
    /// anchor. A time of day ("in the evening") or a bare month ("sometime in
    /// June") is still ambiguous, so neither counts as an anchor on its own.
    private static func hasVagueTiming(_ text: String) -> Bool {
        let lower = text.lowercased()
        guard vagueTimingWords.contains(where: { lower.contains($0) }) else { return false }
        if dayAnchorWords.contains(where: { lower.contains($0) }) { return false }
        if lower.range(of: "\\b\\d{1,2}/\\d{1,2}", options: .regularExpression) != nil { return false }
        if lower.range(of: "\\b\\d{1,2}(st|nd|rd|th)\\b", options: .regularExpression) != nil { return false }
        if lower.range(of: "\\b(\(monthPattern))\\s+\\d{1,2}\\b", options: .regularExpression) != nil { return false }
        if lower.range(of: "\\b\\d{1,2}\\s+(\(monthPattern))\\b", options: .regularExpression) != nil { return false }
        if lower.range(of: "\\bin\\s+(a|an|\\d+)\\s+(day|week|month)s?\\b", options: .regularExpression) != nil { return false }
        return true
    }

    /// Groq's 8,000-token-per-minute bucket is shared by the system prompt, the
    /// tool schemas and the conversation. Keeping the last few turns bounded
    /// leaves room for the schedule context and avoids a 429 on long chats.
    private static let historyLimit = 10
    private static let historyCharacterLimit = 1_000

    private static func history(for conversationID: UUID, in context: ModelContext) -> [AIMessage] {
        let messages = (try? context.fetch(FetchDescriptor<ChatMessage>(sortBy: [SortDescriptor(\ChatMessage.timestamp)]))) ?? []
        return messages
            .filter { $0.conversationID == conversationID }
            .suffix(historyLimit)
            .map { AIMessage(role: $0.role, content: String($0.content.prefix(historyCharacterLimit))) }
    }

    private static func scheduleContext(in context: ModelContext) -> String {
        let events = (try? context.fetch(FetchDescriptor<OnyxEvent>(sortBy: [SortDescriptor(\OnyxEvent.startDate)]))) ?? []
        let tasks = (try? context.fetch(FetchDescriptor<OnyxTask>(sortBy: [SortDescriptor(\OnyxTask.dueDate)]))) ?? []
        let eventLines = events.map { event in
            "- \(event.startDate.formatted(date: .complete, time: .shortened))–\(event.endDate.formatted(date: .omitted, time: .shortened)): \(event.title) [\(event.categoryRaw)]\(event.location.isEmpty ? "" : " at \(event.location)")\(event.detail.isEmpty ? "" : " — \(event.detail)")"
        }
        let taskLines = tasks.map { task in
            "- [\(task.isCompleted ? "Completed" : "Open"), \(task.priorityRaw)] \(task.title)\(task.dueDate.map { " — due \($0.formatted(date: .complete, time: .shortened))" } ?? "") [\(task.category)]\(task.detail.isEmpty ? "" : " — \(task.detail)")"
        }
        let zone = TimeZone.current.abbreviation() ?? TimeZone.current.identifier
        return "Current date and time: \(Date.now.formatted(date: .complete, time: .shortened)) (\(zone)). The following is the user's complete ONYX calendar and task list. Use it to answer planning questions and to avoid adding duplicates. You can add, move and delete events, and add, complete and delete tasks, with your tools.\nEVENTS:\n\(eventLines.isEmpty ? "No events." : eventLines.joined(separator: "\n"))\nTASKS:\n\(taskLines.isEmpty ? "No tasks." : taskLines.joined(separator: "\n"))"
    }

    /// Each successful write is listed explicitly, questions are shown without a
    /// checkmark, and a failed write is never reported as done. When the model
    /// asks which of several entries was meant, its prose is dropped: a model
    /// sentence such as "Marked it complete" must never sit above "Which one?",
    /// because no write happened.
    private static func composedReply(_ message: String, confirmations: [String], clarifications: [String], failed: Int) -> String {
        var parts: [String] = []
        let body = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if clarifications.isEmpty, !body.isEmpty { parts.append(body) }
        if !clarifications.isEmpty { parts.append(clarifications.joined(separator: "\n")) }
        if !confirmations.isEmpty { parts.append(confirmations.map { "✓ \($0)" }.joined(separator: "\n")) }
        if failed > 0 {
            parts.append("I couldn't make \(failed == 1 ? "that change" : "those changes"). Could you repeat the details?")
        }
        let text = parts.joined(separator: "\n\n")
        return text.isEmpty ? "I'm not sure how to help with that." : text
    }
}
