import Foundation
import SwiftData
import UserNotifications
import Security

struct BuddyConfiguration: Codable { var name: String; var personality: String; var communicationStyle: String; var customInstructions: String }
struct AIChatRequest: Codable { var conversationID: UUID; var messages: [AIMessage]; var buddy: BuddyConfiguration; var context: String }
struct AIMessage: Codable { var role: String; var content: String }
struct AIChatResponse: Codable { var message: String; var actions: [AIAction]? }
struct AIAction: Codable, Identifiable { var id = UUID(); var name: String; var arguments: [String: String] }
enum AIServiceError: Error { case invalidURL, badResponse, server(Int), unavailable }
protocol AIService { func send(_ request: AIChatRequest) async throws -> AIChatResponse }
enum GroqKeychain {
    private static let service = "com.nex.companion.groq"
    static func load() -> String? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func save(_ key: String) throws {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
        SecItemDelete(query as CFDictionary)
        guard let data = key.data(using: .utf8) else { throw AIServiceError.unavailable }
        var item = query; item[kSecValueData as String] = data; item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw AIServiceError.unavailable }
    }
    static func delete() { SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service] as CFDictionary) }
}
struct GroqAIService: AIService {
    let apiKey: String
    let model: String
    func send(_ request: AIChatRequest) async throws -> AIChatResponse {
        guard let url = URL(string: "https://api.groq.com/openai/v1/chat/completions") else { throw AIServiceError.invalidURL }
        var messages = [AIMessage(role: "system", content: "You are \(request.buddy.name), a personal planning companion. Personality: \(request.buddy.personality). Communication style: \(request.buddy.communicationStyle). Instructions: \(request.buddy.customInstructions). Context: \(request.context). Be honest about what you can access and do.")]
        messages.append(contentsOf: request.messages)
        var r = URLRequest(url: url); r.httpMethod = "POST"; r.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization"); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: ["model": model, "messages": messages.map { ["role": $0.role, "content": $0.content] }, "temperature": 0.7])
        let (data, response) = try await URLSession.shared.data(for: r)
        guard let http = response as? HTTPURLResponse else { throw AIServiceError.badResponse }
        guard (200..<300).contains(http.statusCode) else { throw AIServiceError.server(http.statusCode) }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any], let choices = json["choices"] as? [[String: Any]], let first = choices.first, let message = first["message"] as? [String: Any] else { throw AIServiceError.badResponse }
        let content: String
        if let text = message["content"] as? String { content = text }
        else if let parts = message["content"] as? [[String: Any]] { content = parts.compactMap { $0["text"] as? String }.joined(separator: "\n") }
        else { throw AIServiceError.badResponse }
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw AIServiceError.badResponse }
        return AIChatResponse(message: Self.readableContent(content), actions: nil)
    }
    private static func readableContent(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let unfenced = trimmed.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = unfenced.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data), let fields = object as? [String: Any] else { return trimmed }
        for key in ["message", "response", "answer", "content"] { if let value = fields[key] as? String, !value.isEmpty { return value } }
        return trimmed
    }
}
struct BackendAIService: AIService {
    let baseURL: URL
    init?(configuredURL: String) { guard let url = URL(string: configuredURL), url.scheme == "https" || url.host == "localhost" else { return nil }; baseURL = url }
    func send(_ request: AIChatRequest) async throws -> AIChatResponse { var url = baseURL; url.append(path: "v1/chat"); var r = URLRequest(url: url); r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONEncoder().encode(request); let (data, response) = try await URLSession.shared.data(for: r); guard let http = response as? HTTPURLResponse else { throw AIServiceError.badResponse }; guard (200..<300).contains(http.statusCode) else { throw AIServiceError.server(http.statusCode) }; return try JSONDecoder().decode(AIChatResponse.self, from: data) }
}
struct UnconfiguredAIService: AIService { func send(_ request: AIChatRequest) async throws -> AIChatResponse { throw AIServiceError.unavailable } }

enum ToolIntent { case createEvent(title: String, date: Date, category: EventCategory), createTask(title: String, due: Date?), completeTask(query: String), deleteEvent(id: UUID) }
@MainActor final class ToolExecutor {
    func execute(_ intent: ToolIntent, in context: ModelContext, confirmed: Bool = false) throws {
        switch intent {
        case let .createEvent(title, date, category): context.insert(NexEvent(title: title, startDate: date, category: category))
        case let .createTask(title, due): context.insert(NexTask(title: title, dueDate: due))
        case let .completeTask(query): let descriptor = FetchDescriptor<NexTask>(); if let task = try context.fetch(descriptor).first(where: { $0.title.localizedCaseInsensitiveContains(query) }) { task.isCompleted = true; task.completedAt = .now }
        case let .deleteEvent(id): guard confirmed else { return }; if let event = try context.fetch(FetchDescriptor<NexEvent>()).first(where: { $0.id == id }) { context.delete(event) }
        }
    }
}
@MainActor final class NotificationService {
    private let center = UNUserNotificationCenter.current()
    func requestPermission() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false }
    private let leadTime: TimeInterval = 150
    func scheduleEvent(_ event: NexEvent, buddyName: String = "NEX") async throws {
        let fireDate = event.startDate.addingTimeInterval(-leadTime); guard fireDate > .now else { cancelEvent(event); return }
        guard await requestPermission() else { throw AIServiceError.unavailable }
        try await schedule(title: "\(buddyName) · coming up", body: "\(event.title) starts in about 2 minutes.", at: fireDate, identifier: "event-\(event.id.uuidString)")
    }
    func scheduleTask(_ task: NexTask, buddyName: String = "NEX") async throws {
        guard !task.isCompleted, let dueDate = task.dueDate else { cancelTask(task); return }
        let fireDate = dueDate.addingTimeInterval(-leadTime); guard fireDate > .now else { cancelTask(task); return }
        guard await requestPermission() else { throw AIServiceError.unavailable }
        try await schedule(title: "\(buddyName) · task due soon", body: "\(task.title) is due in about 2 minutes. You’ve got this.", at: fireDate, identifier: "task-\(task.id.uuidString)")
    }
    func scheduleTest() async throws {
        guard await requestPermission() else { throw AIServiceError.unavailable }
        try await schedule(title: "NEX test notification", body: "Notifications are working on this device.", at: .now.addingTimeInterval(5), identifier: "nex-test-notification")
    }
    func cancelEvent(_ event: NexEvent) { cancel(identifier: "event-\(event.id.uuidString)") }
    func cancelTask(_ task: NexTask) { cancel(identifier: "task-\(task.id.uuidString)") }
    func sync(events: [NexEvent], tasks: [NexTask], buddyName: String) async {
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
    func refresh(_ reminders: [NexReminder]) async throws { let pending = await center.pendingNotificationRequests(); let limit = max(0, 60 - pending.count); for item in reminders.filter({ $0.isEnabled && $0.scheduledDate > .now }).sorted(by: { $0.scheduledDate < $1.scheduledDate }).prefix(limit) { try await schedule(title: "NEX reminder", body: item.title, at: item.scheduledDate, identifier: item.id.uuidString) } }
}
