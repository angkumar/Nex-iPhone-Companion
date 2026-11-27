import Foundation
import SwiftData
import SwiftUI

enum EventCategory: String, CaseIterable, Codable, Identifiable { case school = "School", test = "Test", homework = "Homework", extracurricular = "Activity", personal = "Personal", appointment = "Appointment", other = "Other"; var id: String { rawValue }; var icon: String { switch self { case .school: "book.closed.fill"; case .test: "pencil.and.list.clipboard"; case .homework: "doc.text.fill"; case .extracurricular: "figure.run"; case .personal: "sparkles"; case .appointment: "cross.case.fill"; case .other: "circle.grid.2x2.fill" } } }
enum TaskPriority: String, CaseIterable, Codable, Identifiable { case low = "Low", medium = "Medium", high = "High"; var id: String { rawValue } }

@Model final class NexEvent {
    @Attribute(.unique) var id: UUID; var title: String; var detail: String; var startDate: Date; var endDate: Date; var categoryRaw: String; var location: String; var isAllDay: Bool; var importance: Int; var createdAt: Date; var updatedAt: Date
    var category: EventCategory { EventCategory(rawValue: categoryRaw) ?? .other }
    init(title: String, detail: String = "", startDate: Date, endDate: Date? = nil, category: EventCategory = .personal, location: String = "", isAllDay: Bool = false, importance: Int = 1) { id = UUID(); self.title = title; self.detail = detail; self.startDate = startDate; self.endDate = endDate ?? startDate.addingTimeInterval(3600); categoryRaw = category.rawValue; self.location = location; self.isAllDay = isAllDay; self.importance = importance; createdAt = .now; updatedAt = .now }
}
@Model final class NexTask {
    @Attribute(.unique) var id: UUID; var title: String; var detail: String; var dueDate: Date?; var priorityRaw: String; var category: String; var isCompleted: Bool; var associatedEventID: UUID?; var createdAt: Date; var completedAt: Date?
    var priority: TaskPriority { TaskPriority(rawValue: priorityRaw) ?? .medium }
    init(title: String, detail: String = "", dueDate: Date? = nil, priority: TaskPriority = .medium, category: String = "Personal", associatedEventID: UUID? = nil) { id = UUID(); self.title = title; self.detail = detail; self.dueDate = dueDate; priorityRaw = priority.rawValue; self.category = category; isCompleted = false; self.associatedEventID = associatedEventID; createdAt = .now }
}
@Model final class NexReminder { @Attribute(.unique) var id: UUID; var title: String; var scheduledDate: Date; var associatedEventID: UUID?; var associatedTaskID: UUID?; var isDelivered: Bool; var isEnabled: Bool; init(title: String, scheduledDate: Date, eventID: UUID? = nil, taskID: UUID? = nil) { id = UUID(); self.title = title; self.scheduledDate = scheduledDate; associatedEventID = eventID; associatedTaskID = taskID; isDelivered = false; isEnabled = true } }
@Model final class BuddyProfile { @Attribute(.unique) var id: UUID; var name: String; var personality: String; var communicationStyle: String; var customInstructions: String; var avatarIdentifier: String; init(name: String = "Nova", personality: String = "Warm, thoughtful, and quietly motivating", style: String = "Clear and encouraging", instructions: String = "") { id = UUID(); self.name = name; self.personality = personality; communicationStyle = style; customInstructions = instructions; avatarIdentifier = "sparkles" } }
@Model final class ChatMessage { @Attribute(.unique) var id: UUID; var content: String; var role: String; var timestamp: Date; var conversationID: UUID; init(_ content: String, role: String, conversationID: UUID) { id = UUID(); self.content = content; self.role = role; timestamp = .now; self.conversationID = conversationID } }
@Model final class UserProfile { @Attribute(.unique) var id: UUID; var name: String; var email: String; var preferences: String; var quietStartHour: Int; var quietEndHour: Int; var notificationsEnabled: Bool; init(name: String = "Alex", email: String = "") { id = UUID(); self.name = name; self.email = email; preferences = ""; quietStartHour = 22; quietEndHour = 8; notificationsEnabled = true } }

enum NEXDesign {
    static let background = Color(hex: 0xFBF8F4), surface = Color(hex: 0xF4EEE8), card = Color(hex: 0xFFFEFC), purple = Color(hex: 0xB77E79), lavender = Color(hex: 0xA76568), secondary = Color(hex: 0x887E78), ink = Color(hex: 0x342F2C), peach = Color(hex: 0xF2D8CC), sage = Color(hex: 0xDCE8DD)
}
extension Color { init(hex: UInt) { self.init(.sRGB, red: Double((hex >> 16) & 255)/255, green: Double((hex >> 8) & 255)/255, blue: Double(hex & 255)/255, opacity: 1) } }
