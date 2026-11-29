import Foundation
import SwiftData
import UserNotifications

struct BuddyConfiguration: Codable { var name: String; var personality: String; var communicationStyle: String; var customInstructions: String }
struct AIChatRequest: Codable { var conversationID: UUID; var messages: [AIMessage]; var buddy: BuddyConfiguration; var context: String; var spoken: Bool? = nil }
struct AIMessage: Codable { var role: String; var content: String }
struct AIChatResponse: Codable { var message: String; var actions: [AIAction]? }
struct AIAction: Codable, Identifiable { var id = UUID(); var name: String; var arguments: [String: String] = [:] }

/// The tools the assistant may call. Schemas are sent to the model on every request;
/// arguments are validated again in `ToolExecutor` before anything is written.
enum AITool {
    static var definitions: [[String: Any]] { [createEvent, createTask, updateEvent, deleteEvent, completeTask, deleteTask] }

    private static func function(named name: String, description: String, properties: [String: Any], required: [String]) -> [String: Any] {
        let parameters: [String: Any] = ["type": "object", "properties": properties, "required": required]
        let body: [String: Any] = ["name": name, "description": description, "parameters": parameters]
        return ["type": "function", "function": body]
    }

    private static var createEvent: [String: Any] {
        let category: [String: Any] = ["type": "string", "enum": EventCategory.allCases.map(\.rawValue), "description": "The best-fitting category."]
        let properties: [String: Any] = [
            "title": ["type": "string", "description": "Short event title. Leave the date, time and place out unless they are part of the name."],
            "start": ["type": "string", "description": "Local start date and time as YYYY-MM-DDTHH:mm, or YYYY-MM-DD when the event lasts all day."],
            "end": ["type": "string", "description": "Optional local end date and time, same format as start."],
            "all_day": ["type": "boolean", "description": "True only when the event lasts all day."],
            "location": ["type": "string", "description": "The place, address or room the user named."],
            "category": category,
            "notes": ["type": "string", "description": "Extra detail the user mentioned."]
        ]
        return function(named: "create_event", description: "Create a calendar event. Use it whenever the user asks to schedule, add, book or plan something on their calendar.", properties: properties, required: ["title", "start"])
    }

    private static var createTask: [String: Any] {
        let priority: [String: Any] = ["type": "string", "enum": TaskPriority.allCases.map(\.rawValue), "description": "How urgent the task is."]
        let properties: [String: Any] = [
            "title": ["type": "string", "description": "Short task title."],
            "due": ["type": "string", "description": "Optional local due date and time as YYYY-MM-DDTHH:mm, or YYYY-MM-DD."],
            "priority": priority,
            "category": ["type": "string", "description": "A short label such as School, Personal or Work."],
            "notes": ["type": "string", "description": "Extra detail the user mentioned."]
        ]
        return function(named: "create_task", description: "Add a to-do item to the user's task list. Use it whenever they ask to add, remember or note something they need to do.", properties: properties, required: ["title"])
    }

    private static var updateEvent: [String: Any] {
        let properties: [String: Any] = [
            "title": ["type": "string", "description": "Words from the title of the existing event to move."],
            "start": ["type": "string", "description": "New local start date and time as YYYY-MM-DDTHH:mm, or YYYY-MM-DD to keep the event's time and move it to that day."],
            "end": ["type": "string", "description": "Optional new local end date and time, same format as start. The existing duration is kept when omitted."],
            "all_day": ["type": "boolean", "description": "True to turn the event into an all-day event."],
            "current_start": ["type": "string", "description": "Optional existing start date and time (YYYY-MM-DDTHH:mm). Use it to pick the right entry when several events share a title."]
        ]
        return function(named: "update_event", description: "Move or reschedule one of the user's existing calendar events. Use it whenever they ask to move, shift, reschedule or change the date or time of an event.", properties: properties, required: ["title", "start"])
    }

    private static var deleteEvent: [String: Any] {
        let properties: [String: Any] = [
            "title": ["type": "string", "description": "Words from the title of the event to delete."],
            "current_start": ["type": "string", "description": "Optional existing start date and time (YYYY-MM-DDTHH:mm). Use it to pick the right entry when several events share a title."]
        ]
        return function(named: "delete_event", description: "Delete an event from the user's calendar. Use it whenever they ask to delete, cancel or remove a calendar event.", properties: properties, required: ["title"])
    }

    private static var deleteTask: [String: Any] {
        let properties: [String: Any] = [
            "title": ["type": "string", "description": "Words from the title of the task to delete."],
            "current_due": ["type": "string", "description": "Optional existing due date (YYYY-MM-DDTHH:mm). Use it to pick the right entry when several tasks share a title."]
        ]
        return function(named: "delete_task", description: "Delete a task from the user's task list. Use it whenever they ask to delete, cancel or remove a task.", properties: properties, required: ["title"])
    }

    private static var completeTask: [String: Any] {
        let properties: [String: Any] = ["title": ["type": "string", "description": "Words from the title of the task that is finished."]]
        return function(named: "complete_task", description: "Mark one of the user's existing tasks as completed.", properties: properties, required: ["title"])
    }
}
enum AIServiceError: Error { case invalidURL, badResponse, server(Int), rateLimited(retryAfter: TimeInterval?), unavailable }
protocol AIService { func send(_ request: AIChatRequest) async throws -> AIChatResponse }
/// Build-time configuration. The assistant is configured here rather than in the UI.
/// Do not commit a live key to public source control.
enum Secrets {
    /// Groq API key used for the assistant. The key itself lives in the untracked
    /// `NEX/Secrets.local.xcconfig`, which `.gitignore` excludes, and is injected
    /// through the generated Info.plist at build time so no live key is committed.
    /// If the file is missing the app still builds and reports chat as unconfigured.
    static let groqAPIKey: String = {
        let raw = Bundle.main.object(forInfoDictionaryKey: "GroqApiKey") as? String ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // An unresolved build setting arrives verbatim as "$(GROQ_API_KEY)".
        return trimmed.hasPrefix("$(") ? "" : trimmed
    }()
    /// Groq model identifier. Groq's gpt-oss models do not support parallel
    /// tool calls, so a compound request would only perform its first action.
    /// This is the model available on this key that supports parallel tool
    /// calling, which the tool loop relies on.
    static let groqModel = "qwen/qwen3.8-27b"

    static var isChatConfigured: Bool {
        !groqAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
struct GroqAIService: AIService {
    let apiKey: String
    let model: String

    func send(_ request: AIChatRequest) async throws -> AIChatResponse {
        guard let url = URL(string: "https://api.groq.com/openai/v1/chat/completions") else { throw AIServiceError.invalidURL }
        var messages: [[String: Any]] = [["role": "system", "content": Self.systemPrompt(for: request)]]
        messages.append(contentsOf: request.messages.map { ["role": $0.role, "content": $0.content] })
        // Groq's free tier for this model allows 8,000 tokens per minute. A
        // spoken turn only needs a sentence or two, and the chat answer is
        // capped so one long reply cannot exhaust the whole minute.
        let completionLimit = request.spoken == true ? 400 : 800
        let body: [String: Any] = [
            "model": model,
            "messages": messages,
            "temperature": 0.4,
            "max_completion_tokens": completionLimit,
            "tools": AITool.definitions,
            "tool_choice": "auto",
            "parallel_tool_calls": true
        ]
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        // A short 429 is usually a token bucket refilling. Retry only when the
        // provider says it will be quick; otherwise let the UI explain the wait
        // instead of leaving the person in silence.
        var attempt = 0
        while true {
            let (data, response) = try await URLSession.shared.data(for: r)
            guard let http = response as? HTTPURLResponse else { throw AIServiceError.badResponse }
            if http.statusCode == 429 {
                let limit = Self.rateLimit(from: http, data: data)
                let fallback: TimeInterval = attempt == 0 ? 1.5 : 3
                let delay = limit.delay ?? fallback
                if attempt < 2, !limit.isDaily, delay <= 4 {
                    attempt += 1
                    try await Task.sleep(nanoseconds: UInt64(max(0.2, delay) * 1_000_000_000))
                    continue
                }
                throw AIServiceError.rateLimited(retryAfter: limit.delay)
            }
            guard (200..<300).contains(http.statusCode) else { throw AIServiceError.server(http.statusCode) }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any], let choices = json["choices"] as? [[String: Any]], let first = choices.first, let message = first["message"] as? [String: Any] else { throw AIServiceError.badResponse }

            let decoded = Self.decode(Self.text(from: message))
            var actions = decoded.actions
            if let calls = message["tool_calls"] as? [[String: Any]] {
                for call in calls {
                    guard let function = call["function"] as? [String: Any], let name = function["name"] as? String else { continue }
                    actions.append(AIAction(name: name, arguments: Self.arguments(from: function["arguments"])))
                }
            }
            let content = decoded.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !content.isEmpty || !actions.isEmpty else { throw AIServiceError.badResponse }
            return AIChatResponse(message: content, actions: actions.isEmpty ? nil : actions)
        }
    }

    private struct RateLimit {
        var delay: TimeInterval?
        var isDaily: Bool
    }

    /// Reads whichever hint the provider sent: the standard Retry-After header,
    /// Groq's reset headers, or the "try again in 7.5s" text in the error body.
    private static func rateLimit(from http: HTTPURLResponse, data: Data) -> RateLimit {
        var delay: TimeInterval?
        var isDaily = false

        if let raw = http.value(forHTTPHeaderField: "retry-after"), let value = Double(raw) {
            delay = value
        }

        if let body = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = body["error"] as? [String: Any] {
            let message = error["message"] as? String ?? ""
            let lower = message.lowercased()
            isDaily = lower.contains("per day") || lower.contains("daily") || lower.contains("tokens per day") || lower.contains("tpd") || lower.contains("requests per day") || lower.contains("rpd")
            if let code = error["code"] as? String, code.lowercased().contains("daily") { isDaily = true }
            if delay == nil, let value = retrySeconds(in: message) { delay = value }
        }

        if delay == nil {
            var reset: TimeInterval = 0
            for header in ["x-ratelimit-reset-tokens", "x-ratelimit-reset-requests"] {
                if let raw = http.value(forHTTPHeaderField: header), let value = duration(raw) {
                    reset = max(reset, value)
                }
            }
            if reset > 0 { delay = reset }
        }

        return RateLimit(delay: delay, isDaily: isDaily)
    }

    /// Parses the delay from a message such as "Please try again in 7.5s" or
    /// "try again in 1m26.4s" without depending on a regex engine.
    private static func retrySeconds(in message: String) -> TimeInterval? {
        guard let range = message.range(of: "try again in", options: .caseInsensitive) else { return nil }
        return duration(String(message[range.upperBound...]))
    }

    /// Parses durations such as "105ms", "1.2s" or "1m26.4s" from Groq's
    /// reset headers.
    private static func duration(_ raw: String) -> TimeInterval? {
        var scanner = Scanner(string: raw)
        var total: TimeInterval = 0
        var found = false
        while !scanner.isAtEnd {
            if let value = scanner.scanDouble() {
                guard let unit = scanner.scanCharacters(from: .letters)?.lowercased() else { return nil }
                switch unit {
                case "ms": total += value / 1_000
                case "s", "sec", "secs", "second", "seconds": total += value
                case "m", "min", "mins", "minute", "minutes": total += value * 60
                case "h", "hr", "hrs", "hour", "hours": total += value * 3_600
                default: return found && total > 0 ? total : nil
                }
                found = true
            } else if scanner.scanCharacter() == nil {
                break
            }
        }
        return found && total > 0 ? total : nil
    }

    /// Tool use is only useful if the model knows today's date, how to format the
    /// values it extracts, and that it is allowed to write to the schedule.
    private static func systemPrompt(for request: AIChatRequest) -> String {
        """
        You are \(request.buddy.name), a personal planning companion. Personality: \(request.buddy.personality). Communication style: \(request.buddy.communicationStyle). Instructions: \(request.buddy.customInstructions).

        \(request.context)

        You can add, move and delete events, add and complete tasks, and delete tasks with the create_event, update_event, delete_event, create_task, complete_task and delete_task tools.
        - When the user asks to add, schedule, book, plan or put something on their calendar, call create_event. Pull out the title, date, time and place from whatever order they appear in.
        - When the user asks to add a to-do, task, errand or reminder to their list, call create_task. A reminder is a task with a due date and time.
        - When the user asks to move, shift, reschedule or change the date or time of an existing event, call update_event with words from its title and the new start. A date-only start keeps the event's existing time and duration.
        - When the user asks to delete, cancel or remove an existing event, call delete_event with words from its title. For a task, call delete_task.
        - When the user says something is done or finished, call complete_task with words from its title.
        - Resolve relative dates and times ("tomorrow", "next Friday", "at 3pm", "in two hours") against the current date and time above, in the device's time zone. Never ask the user to convert a date you can work out yourself.
        - Format dates as YYYY-MM-DDTHH:mm in local time, or YYYY-MM-DD for an all-day event.
        - Use only details the user actually gave. Do not invent a location, a duration or a title. If an event has no time, use 09:00. If a task has a date but no time, use 09:00.
        - If the user is vague about when ("soon", "sometime", "later", "this week"), do not guess a date. Ask one short question that offers a concrete day, then wait for the answer.
        - If a required detail is genuinely missing (for example no date at all for an event), ask one short question instead of calling a tool.
        - If a completion, move or delete request could match more than one entry, ask which one before calling the tool. If the person identifies it by its current date, pass current_start (events) or current_due (tasks).
        - One message may ask for several changes. Call every tool needed for every item in the same response, in the order given — do not stop after the first. Never skip, merge or repeat an item. For example, “schedule a meeting tomorrow and add tasks A and B for today” needs three tool calls.
        - Never move or delete anything the user did not name. After all the tools succeed, reply with one short sentence confirming everything that changed.
        \(request.spoken == true ? "- This reply will be read aloud. Answer in one or two short, natural sentences with no markdown, lists or emoji." : "")
        Be honest about what you can access and do.
        """
    }

    private static func text(from message: [String: Any]) -> String {
        if let text = message["content"] as? String { return text }
        if let parts = message["content"] as? [[String: Any]] { return parts.compactMap { $0["text"] as? String }.joined(separator: "\n") }
        return ""
    }

    /// Accepts assistant text that is either plain conversational prose or a JSON
    /// envelope (a ``message`` plus an ``actions`` array), which some models produce
    /// even when native tool calling is available.
    private static func decode(_ raw: String) -> (text: String, actions: [AIAction]) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let unfenced = trimmed.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard unfenced.hasPrefix("{"), let data = unfenced.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return (trimmed, []) }
        var text = ""
        for key in ["message", "response", "answer", "content"] {
            if let value = object[key] as? String, !value.isEmpty { text = value; break }
        }
        var actions: [AIAction] = []
        if let list = object["actions"] as? [[String: Any]] {
            for entry in list {
                guard let name = entry["name"] as? String else { continue }
                actions.append(AIAction(name: name, arguments: arguments(from: entry["arguments"] ?? entry["parameters"])))
            }
        }
        if text.isEmpty && !actions.isEmpty { return ("", actions) }
        return (text.isEmpty ? trimmed : text, actions)
    }

    private static func arguments(from value: Any?) -> [String: String] {
        if let text = value as? String, let data = text.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return arguments(from: object)
        }
        guard let object = value as? [String: Any] else { return [:] }
        var result: [String: String] = [:]
        for (key, item) in object {
            if let flag = item as? NSNumber, CFGetTypeID(flag) == CFBooleanGetTypeID() {
                result[key] = flag.boolValue ? "true" : "false"
            } else if let number = item as? NSNumber {
                result[key] = number.stringValue
            } else if let string = item as? String {
                result[key] = string
            } else if !(item is NSNull) {
                if let data = try? JSONSerialization.data(withJSONObject: item), let string = String(data: data, encoding: .utf8) { result[key] = string }
            }
        }
        return result
    }
}
struct BackendAIService: AIService {
    let baseURL: URL
    init?(configuredURL: String) { guard let url = URL(string: configuredURL), url.scheme == "https" || url.host == "localhost" else { return nil }; baseURL = url }
    func send(_ request: AIChatRequest) async throws -> AIChatResponse { var url = baseURL; url.append(path: "v1/chat"); var r = URLRequest(url: url); r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONEncoder().encode(request); let (data, response) = try await URLSession.shared.data(for: r); guard let http = response as? HTTPURLResponse else { throw AIServiceError.badResponse }; guard (200..<300).contains(http.statusCode) else { throw AIServiceError.server(http.statusCode) }; return try JSONDecoder().decode(AIChatResponse.self, from: data) }
}
struct UnconfiguredAIService: AIService { func send(_ request: AIChatRequest) async throws -> AIChatResponse { throw AIServiceError.unavailable } }

/// Parses the date strings the model returns. ISO 8601 without a time zone is
/// treated as local time, and natural phrases are a last-resort fallback.
enum ChatDateParser {
    struct Parsed { var date: Date; var hasTime: Bool }

    static func parse(_ raw: String, calendar: Calendar = .current) -> Parsed? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: text) { return Parsed(date: date, hasTime: true) }
        if let date = ISO8601DateFormatter().date(from: text) { return Parsed(date: date, hasTime: true) }
        for format in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm", "M/d/yyyy HH:mm", "M/d/yyyy h:mm a"] {
            if let date = formatter(format).date(from: text) { return Parsed(date: date, hasTime: true) }
        }
        for format in ["yyyy-MM-dd", "M/d/yyyy"] {
            if let date = formatter(format).date(from: text) { return Parsed(date: calendar.startOfDay(for: date), hasTime: false) }
        }
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            if let match = detector.firstMatch(in: text, range: range), let date = match.date {
                let lowered = text.lowercased()
                let hasTime = lowered.contains(":") || lowered.contains("am") || lowered.contains("pm") || lowered.contains(" at ") || lowered.contains("noon") || lowered.contains("midnight")
                return Parsed(date: date, hasTime: hasTime)
            }
        }
        return nil
    }

    static func applying(time: Parsed, to date: Parsed, calendar: Calendar = .current) -> Parsed {
        let parts = calendar.dateComponents([.hour, .minute], from: time.date)
        guard let hour = parts.hour, let minute = parts.minute else { return date }
        let combined = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date.date) ?? date.date
        return Parsed(date: combined, hasTime: true)
    }

    static func atNine(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: 9, minute: 0, second: 0, of: date) ?? date
    }

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = format
        return formatter
    }
}

extension EventCategory {
    /// Maps a model-provided label or a title onto the closest existing category.
    static func inferred(from raw: String, title: String) -> EventCategory {
        let label = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let exact = EventCategory.allCases.first(where: { $0.rawValue.lowercased() == label }) { return exact }
        let text = "\(label) \(title)".lowercased()
        if text.contains("exam") || text.contains("test") || text.contains("quiz") || text.contains("midterm") || text.contains("final") { return .test }
        if text.contains("homework") || text.contains("assignment") || text.contains("essay") || text.contains("paper") { return .homework }
        if text.contains("class") || text.contains("lecture") || text.contains("school") || text.contains("seminar") || text.contains("study") { return .school }
        if text.contains("practice") || text.contains("game") || text.contains("match") || text.contains("club") || text.contains("rehearsal") || text.contains("workout") || text.contains("gym") { return .extracurricular }
        if text.contains("doctor") || text.contains("dentist") || text.contains("appointment") || text.contains("clinic") || text.contains("therapy") { return .appointment }
        if text.contains("birthday") || text.contains("dinner") || text.contains("party") || text.contains("meet") || text.contains("lunch") || text.contains("coffee") || text.contains("personal") { return .personal }
        return .other
    }
}

/// A completed write plus the record that was created, so the caller can schedule
/// a notification and show the user what changed.
struct ToolOutcome {
    enum Kind { case completed, clarification }
    var kind: Kind = .completed
    var summary: String
    var event: OnyxEvent? = nil
    var task: OnyxTask? = nil
    /// Identifier of a pending notification to remove when an entry is deleted.
    var cancelledNotification: String? = nil
}

/// Turns an assistant tool call into a local SwiftData write. Arguments are treated
/// as untrusted input and validated here, never used raw.
@MainActor final class ToolExecutor {
    @discardableResult
    func execute(_ action: AIAction, in context: ModelContext) -> ToolOutcome? {
        switch action.name {
        case "create_event": return createEvent(action.arguments, in: context)
        case "create_task": return createTask(action.arguments, in: context)
        case "update_event": return updateEvent(action.arguments, in: context)
        case "delete_event": return deleteEvent(action.arguments, in: context)
        case "delete_task": return deleteTask(action.arguments, in: context)
        case "complete_task": return completeTask(action.arguments, in: context)
        default: return nil
        }
    }

    private func createEvent(_ arguments: [String: String], in context: ModelContext) -> ToolOutcome? {
        guard let title = value(arguments, ["title", "name", "event", "summary"]),
              let startValue = value(arguments, ["start", "starts", "start_date", "datetime", "date", "when"]),
              var start = ChatDateParser.parse(startValue) else { return nil }
        if let timeValue = value(arguments, ["time", "start_time"]), let time = ChatDateParser.parse(timeValue) {
            start = ChatDateParser.applying(time: time, to: start)
        }
        let allDay = flag(arguments, ["all_day", "is_all_day", "allday"])
        let startDate = !start.hasTime && !allDay ? ChatDateParser.atNine(start.date) : start.date
        let endDate: Date
        if allDay {
            endDate = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: startDate)) ?? startDate.addingTimeInterval(86_399)
        } else if let endValue = value(arguments, ["end", "ends", "end_date"]), let end = ChatDateParser.parse(endValue), end.date > startDate {
            endDate = end.date
        } else if let minutes = Int(value(arguments, ["duration_minutes", "duration"]) ?? ""), minutes > 0 {
            endDate = startDate.addingTimeInterval(TimeInterval(minutes * 60))
        } else {
            endDate = startDate.addingTimeInterval(3600)
        }
        let category = EventCategory.inferred(from: value(arguments, ["category"]) ?? "", title: title)
        let event = OnyxEvent(
            title: title,
            detail: value(arguments, ["notes", "detail", "description"]) ?? "",
            startDate: startDate,
            endDate: endDate,
            category: category,
            location: value(arguments, ["location", "place", "where"]) ?? "",
            isAllDay: allDay
        )
        context.insert(event)
        return ToolOutcome(summary: Self.describe(event), event: event)
    }

    private func createTask(_ arguments: [String: String], in context: ModelContext) -> ToolOutcome? {
        guard let title = value(arguments, ["title", "name", "task", "summary"]) else { return nil }
        var due: Date?
        if let dueValue = value(arguments, ["due", "due_date", "date", "when", "deadline"]), let parsed = ChatDateParser.parse(dueValue) {
            due = parsed.hasTime ? parsed.date : ChatDateParser.atNine(parsed.date)
        }
        let priority = TaskPriority(rawValue: (value(arguments, ["priority"]) ?? "").capitalized) ?? .medium
        let category = EventCategory.inferred(from: value(arguments, ["category"]) ?? "", title: title).rawValue
        let task = OnyxTask(
            title: title,
            detail: value(arguments, ["notes", "detail", "description"]) ?? "",
            dueDate: due,
            priority: priority,
            category: category
        )
        context.insert(task)
        return ToolOutcome(summary: Self.describe(task), task: task)
    }

    private func completeTask(_ arguments: [String: String], in context: ModelContext) -> ToolOutcome? {
        guard let query = value(arguments, ["title", "query", "task", "name"]) else { return nil }
        let tasks = (try? context.fetch(FetchDescriptor<OnyxTask>())) ?? []
        let open = tasks.filter { !$0.isCompleted }
        let matches = open.filter { $0.title.localizedCaseInsensitiveContains(query) || query.localizedCaseInsensitiveContains($0.title) }

        if matches.isEmpty {
            if let alreadyDone = tasks.first(where: { $0.isCompleted && $0.title.localizedCaseInsensitiveContains(query) }) {
                return ToolOutcome(kind: .clarification, summary: "“\(alreadyDone.title)” is already complete.")
            }
            return ToolOutcome(kind: .clarification, summary: "I couldn't find a task matching “\(query)”. Could you say the task name again?")
        }

        // Never pick one of several similar tasks on the user's behalf.
        if matches.count > 1 {
            let names = matches.prefix(3).map { "“\($0.title)”" }.joined(separator: ", ")
            let suffix = matches.count > 3 ? " and others" : ""
            return ToolOutcome(kind: .clarification, summary: "I found more than one match: \(names)\(suffix). Which one should I mark complete?")
        }

        let task = matches[0]
        task.isCompleted = true
        task.completedAt = .now
        return ToolOutcome(summary: "Completed “\(task.title)”.", task: task)
    }

    private func updateEvent(_ arguments: [String: String], in context: ModelContext) -> ToolOutcome? {
        guard let query = value(arguments, ["title", "query", "event", "name"]),
              let startValue = value(arguments, ["start", "starts", "new_start", "date", "when", "to"]),
              let parsed = ChatDateParser.parse(startValue) else { return nil }
        var matches = matchingEvents(query, in: context)
        if let currentValue = value(arguments, ["current_start", "old_start", "existing_start"]),
           let current = ChatDateParser.parse(currentValue) {
            let narrowed = matches.filter { Calendar.current.isDate($0.startDate, inSameDayAs: current.date) }
            if !narrowed.isEmpty { matches = narrowed }
        }
        if matches.isEmpty {
            return ToolOutcome(kind: .clarification, summary: "I couldn't find an event matching “\(query)”. Could you say the event name again?")
        }
        if matches.count > 1 {
            return ToolOutcome(kind: .clarification, summary: "I found more than one match: \(Self.eventList(matches)). Which one should I move?")
        }

        let event = matches[0]
        let duration = event.isAllDay ? 3600 : max(60, event.endDate.timeIntervalSince(event.startDate))
        let allDay: Bool
        if let allDayValue = value(arguments, ["all_day", "is_all_day", "allday"]) {
            allDay = ["true", "yes", "1", "all day", "allday"].contains(allDayValue.lowercased())
        } else if parsed.hasTime {
            allDay = false
        } else {
            allDay = event.isAllDay
        }

        let startDate: Date
        let endDate: Date
        if allDay {
            startDate = Calendar.current.startOfDay(for: parsed.date)
            endDate = Calendar.current.date(byAdding: .day, value: 1, to: startDate) ?? startDate.addingTimeInterval(86_399)
        } else if parsed.hasTime {
            startDate = parsed.date
            if let endValue = value(arguments, ["end", "ends", "end_date"]),
               let end = ChatDateParser.parse(endValue), end.hasTime, end.date > startDate {
                endDate = end.date
            } else {
                endDate = startDate.addingTimeInterval(duration)
            }
        } else {
            // A new day keeps the event's time of day; an all-day event that
            // becomes timed without a time starts at 09:00.
            startDate = timeOfDay(parsed.date, from: event.isAllDay ? ChatDateParser.atNine(parsed.date) : event.startDate)
            endDate = startDate.addingTimeInterval(duration)
        }

        event.startDate = startDate
        event.endDate = endDate
        event.isAllDay = allDay
        event.updatedAt = .now
        return ToolOutcome(summary: Self.describeMove(event), event: event)
    }

    private func deleteEvent(_ arguments: [String: String], in context: ModelContext) -> ToolOutcome? {
        guard let query = value(arguments, ["title", "query", "event", "name"]) else { return nil }
        var matches = matchingEvents(query, in: context)
        if let currentValue = value(arguments, ["current_start", "old_start", "existing_start"]),
           let current = ChatDateParser.parse(currentValue) {
            let narrowed = matches.filter { Calendar.current.isDate($0.startDate, inSameDayAs: current.date) }
            if !narrowed.isEmpty { matches = narrowed }
        }
        if matches.isEmpty {
            return ToolOutcome(kind: .clarification, summary: "I couldn't find an event matching “\(query)”. Could you say the event name again?")
        }
        if matches.count > 1 {
            return ToolOutcome(kind: .clarification, summary: "I found more than one match: \(Self.eventList(matches)). Which one should I delete?")
        }
        let event = matches[0]
        let title = event.title
        let when = Self.when(event)
        let identifier = "event-\(event.id.uuidString)"
        context.delete(event)
        return ToolOutcome(summary: "Deleted “\(title)” — \(when).", cancelledNotification: identifier)
    }

    private func deleteTask(_ arguments: [String: String], in context: ModelContext) -> ToolOutcome? {
        guard let query = value(arguments, ["title", "query", "task", "name"]) else { return nil }
        let tasks = (try? context.fetch(FetchDescriptor<OnyxTask>())) ?? []
        var matches = tasks.filter { $0.title.localizedCaseInsensitiveContains(query) || query.localizedCaseInsensitiveContains($0.title) }
        if let dueValue = value(arguments, ["current_due", "old_due", "existing_due"]),
           let due = ChatDateParser.parse(dueValue) {
            let narrowed = matches.filter { task in
                guard let taskDue = task.dueDate else { return false }
                return Calendar.current.isDate(taskDue, inSameDayAs: due.date)
            }
            if !narrowed.isEmpty { matches = narrowed }
        }
        if matches.isEmpty {
            return ToolOutcome(kind: .clarification, summary: "I couldn't find a task matching “\(query)”. Could you say the task name again?")
        }
        if matches.count > 1 {
            return ToolOutcome(kind: .clarification, summary: "I found more than one match: \(Self.taskList(matches)). Which one should I delete?")
        }
        let task = matches[0]
        let title = task.title
        let identifier = "task-\(task.id.uuidString)"
        context.delete(task)
        return ToolOutcome(summary: "Deleted task “\(title)”.", cancelledNotification: identifier)
    }

    private func matchingEvents(_ query: String, in context: ModelContext) -> [OnyxEvent] {
        let events = (try? context.fetch(FetchDescriptor<OnyxEvent>())) ?? []
        return events
            .filter { $0.title.localizedCaseInsensitiveContains(query) || query.localizedCaseInsensitiveContains($0.title) }
            .sorted { $0.startDate < $1.startDate }
    }

    private func timeOfDay(_ day: Date, from source: Date) -> Date {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: source)
        return Calendar.current.date(bySettingHour: parts.hour ?? 9, minute: parts.minute ?? 0, second: 0, of: day) ?? day
    }

    private func value(_ arguments: [String: String], _ keys: [String]) -> String? {
        for key in keys {
            guard let raw = arguments[key]?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { continue }
            let lowered = raw.lowercased()
            if lowered == "null" || lowered == "none" || lowered == "nil" { continue }
            return raw
        }
        return nil
    }

    private func flag(_ arguments: [String: String], _ keys: [String]) -> Bool {
        guard let raw = value(arguments, keys)?.lowercased() else { return false }
        return ["true", "yes", "1", "all day", "allday"].contains(raw)
    }

    private static func describe(_ event: OnyxEvent) -> String {
        let when = event.isAllDay ? "\(event.startDate.formatted(date: .abbreviated, time: .omitted)) (all day)" : event.startDate.formatted(date: .abbreviated, time: .shortened)
        let place = event.location.isEmpty ? "" : " · \(event.location)"
        return "Event added: \(event.title) — \(when)\(place)"
    }

    private static func describe(_ task: OnyxTask) -> String {
        let due = task.dueDate.map { " — due \($0.formatted(date: .abbreviated, time: .shortened))" } ?? ""
        return "Task added: \(task.title)\(due)"
    }

    private static func when(_ event: OnyxEvent) -> String {
        event.isAllDay ? "\(event.startDate.formatted(date: .abbreviated, time: .omitted)) (all day)" : event.startDate.formatted(date: .abbreviated, time: .shortened)
    }

    private static func describeMove(_ event: OnyxEvent) -> String {
        "Moved “\(event.title)” to \(when(event))"
    }

    private static func eventList(_ events: [OnyxEvent]) -> String {
        let names = events.prefix(3).map { "“\($0.title)” on \(when($0))" }.joined(separator: ", ")
        return names + (events.count > 3 ? " and others" : "")
    }

    private static func taskList(_ tasks: [OnyxTask]) -> String {
        let names = tasks.prefix(3).map { task in
            let due = task.dueDate.map { " on \($0.formatted(date: .abbreviated, time: .shortened))" } ?? ""
            return "“\(task.title)”\(due)"
        }.joined(separator: ", ")
        return names + (tasks.count > 3 ? " and others" : "")
    }
}
@MainActor final class NotificationService {
    private let center = UNUserNotificationCenter.current()
    func requestPermission() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false }
    private let leadTime: TimeInterval = 150
    func scheduleEvent(_ event: OnyxEvent, buddyName: String = "ONYX") async throws {
        let fireDate = event.startDate.addingTimeInterval(-leadTime); guard fireDate > .now else { cancelEvent(event); return }
        guard await requestPermission() else { throw AIServiceError.unavailable }
        try await schedule(title: "\(buddyName) · coming up", body: "\(event.title) starts in about 2 minutes.", at: fireDate, identifier: "event-\(event.id.uuidString)")
    }
    func scheduleTask(_ task: OnyxTask, buddyName: String = "ONYX") async throws {
        guard !task.isCompleted, let dueDate = task.dueDate else { cancelTask(task); return }
        let fireDate = dueDate.addingTimeInterval(-leadTime); guard fireDate > .now else { cancelTask(task); return }
        guard await requestPermission() else { throw AIServiceError.unavailable }
        try await schedule(title: "\(buddyName) · task due soon", body: "\(task.title) is due in about 2 minutes. You’ve got this.", at: fireDate, identifier: "task-\(task.id.uuidString)")
    }
    func scheduleTest() async throws {
        guard await requestPermission() else { throw AIServiceError.unavailable }
        try await schedule(title: "ONYX test notification", body: "Notifications are working on this device.", at: .now.addingTimeInterval(5), identifier: "nex-test-notification")
    }
    func cancelEvent(_ event: OnyxEvent) { cancel(identifier: "event-\(event.id.uuidString)") }
    func cancelTask(_ task: OnyxTask) { cancel(identifier: "task-\(task.id.uuidString)") }
    func sync(events: [OnyxEvent], tasks: [OnyxTask], buddyName: String) async {
        let pending = await center.pendingNotificationRequests()
        pending.filter { $0.identifier.hasPrefix("event-") || $0.identifier.hasPrefix("task-") }.forEach { center.removePendingNotificationRequests(withIdentifiers: [$0.identifier]) }
        let entries: [(Date, String, UUID)] = events.map { ($0.startDate.addingTimeInterval(-leadTime), "event", $0.id) } + tasks.filter { !$0.isCompleted }.compactMap { task in task.dueDate.map { ($0.addingTimeInterval(-leadTime), "task", task.id) } }
        let future = entries.filter { $0.0 > .now }.sorted { $0.0 < $1.0 }.prefix(60)
        guard !future.isEmpty, await requestPermission() else { return }
        for (_, kind, id) in future {
            if kind == "event", let item = events.first(where: { $0.id == id }) { try? await scheduleEvent(item, buddyName: buddyName) }
            if kind == "task", let item = tasks.first(where: { $0.id == id }) { try? await scheduleTask(item, buddyName: buddyName) }
        }
    }
    func schedule(title: String, body: String, at date: Date, identifier: String, quietHours: Range<Int>? = nil) async throws {
        guard date > .now else { return }; var target = date
        if let quietHours { var parts = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: target); if let hour = parts.hour, quietHours.contains(hour) { parts.hour = quietHours.upperBound; parts.minute = 0; target = Calendar.current.date(from: parts) ?? target } }
        let content = UNMutableNotificationContent(); content.title = title; content.body = body; content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: target), repeats: false)
        center.removePendingNotificationRequests(withIdentifiers: [identifier]); try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }
    func cancel(identifier: String) { center.removePendingNotificationRequests(withIdentifiers: [identifier]) }
    func refresh(_ reminders: [OnyxReminder]) async throws { let pending = await center.pendingNotificationRequests(); let limit = max(0, 60 - pending.count); for item in reminders.filter({ $0.isEnabled && $0.scheduledDate > .now }).sorted(by: { $0.scheduledDate < $1.scheduledDate }).prefix(limit) { try await schedule(title: "ONYX reminder", body: item.title, at: item.scheduledDate, identifier: item.id.uuidString) } }
}
