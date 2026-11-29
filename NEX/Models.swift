import Foundation
import SwiftData
import SwiftUI
import UIKit

enum EventCategory: String, CaseIterable, Codable, Identifiable { case school = "School", test = "Test", homework = "Homework", extracurricular = "Activity", personal = "Personal", appointment = "Appointment", other = "Other"; var id: String { rawValue }; var icon: String { switch self { case .school: "book.closed.fill"; case .test: "pencil.and.list.clipboard"; case .homework: "doc.text.fill"; case .extracurricular: "figure.run"; case .personal: "sparkles"; case .appointment: "cross.case.fill"; case .other: "circle.grid.2x2.fill" } } }
enum TaskPriority: String, CaseIterable, Codable, Identifiable { case low = "Low", medium = "Medium", high = "High"; var id: String { rawValue } }

@Model final class OnyxEvent {
    @Attribute(.unique) var id: UUID; var title: String; var detail: String; var startDate: Date; var endDate: Date; var categoryRaw: String; var location: String; var isAllDay: Bool; var importance: Int; var createdAt: Date; var updatedAt: Date
    var category: EventCategory { EventCategory(rawValue: categoryRaw) ?? .other }
    init(title: String, detail: String = "", startDate: Date, endDate: Date? = nil, category: EventCategory = .personal, location: String = "", isAllDay: Bool = false, importance: Int = 1) { id = UUID(); self.title = title; self.detail = detail; self.startDate = startDate; self.endDate = endDate ?? startDate.addingTimeInterval(3600); categoryRaw = category.rawValue; self.location = location; self.isAllDay = isAllDay; self.importance = importance; createdAt = .now; updatedAt = .now }
}
@Model final class OnyxTask {
    @Attribute(.unique) var id: UUID; var title: String; var detail: String; var dueDate: Date?; var priorityRaw: String; var category: String; var isCompleted: Bool; var associatedEventID: UUID?; var createdAt: Date; var completedAt: Date?
    var priority: TaskPriority { TaskPriority(rawValue: priorityRaw) ?? .medium }
    init(title: String, detail: String = "", dueDate: Date? = nil, priority: TaskPriority = .medium, category: String = "Personal", associatedEventID: UUID? = nil) { id = UUID(); self.title = title; self.detail = detail; self.dueDate = dueDate; priorityRaw = priority.rawValue; self.category = category; isCompleted = false; self.associatedEventID = associatedEventID; createdAt = .now }
}
@Model final class OnyxReminder { @Attribute(.unique) var id: UUID; var title: String; var scheduledDate: Date; var associatedEventID: UUID?; var associatedTaskID: UUID?; var isDelivered: Bool; var isEnabled: Bool; init(title: String, scheduledDate: Date, eventID: UUID? = nil, taskID: UUID? = nil) { id = UUID(); self.title = title; self.scheduledDate = scheduledDate; associatedEventID = eventID; associatedTaskID = taskID; isDelivered = false; isEnabled = true } }
@Model final class BuddyProfile { @Attribute(.unique) var id: UUID; var name: String; var personality: String; var communicationStyle: String; var customInstructions: String; var avatarIdentifier: String; init(name: String = "Nova", personality: String = "Warm, thoughtful, and quietly motivating", style: String = "Clear and encouraging", instructions: String = "") { id = UUID(); self.name = name; self.personality = personality; communicationStyle = style; customInstructions = instructions; avatarIdentifier = "sparkles" } }
@Model final class ChatMessage { @Attribute(.unique) var id: UUID; var content: String; var role: String; var timestamp: Date; var conversationID: UUID; init(_ content: String, role: String, conversationID: UUID) { id = UUID(); self.content = content; self.role = role; timestamp = .now; self.conversationID = conversationID } }
@Model final class UserProfile { @Attribute(.unique) var id: UUID; var name: String; var email: String; var preferences: String; var quietStartHour: Int; var quietEndHour: Int; var notificationsEnabled: Bool; init(name: String = "Alex", email: String = "") { id = UUID(); self.name = name; self.email = email; preferences = ""; quietStartHour = 22; quietEndHour = 8; notificationsEnabled = true } }

enum OnyxDesign {
    // Monochrome tokens: paper, ink, and quiet greys. Every token adapts to light and dark.
    static let background = adaptive(light: 0xFFFFFF, dark: 0x0B0B0B)
    static let surface = adaptive(light: 0xF4F4F4, dark: 0x191919)
    static let card = adaptive(light: 0xFFFFFF, dark: 0x141414)
    static let ink = adaptive(light: 0x0A0A0A, dark: 0xF5F5F5)
    static let accent = adaptive(light: 0x111111, dark: 0xF2F2F2)
    static let secondary = adaptive(light: 0x707070, dark: 0x9A9A9A)
    static let fill = adaptive(light: 0xEFEFEF, dark: 0x1E1E1E)
    static let fillMuted = adaptive(light: 0xF6F6F6, dark: 0x181818)
    static let hairline = adaptive(light: 0xE6E6E6, dark: 0x2C2C2C)
    /// Content that sits on an `ink` surface (filled buttons, badges, chat bubbles).
    static let onInk = adaptive(light: 0xFFFFFF, dark: 0x0B0B0B)

    private static func adaptive(light: UInt, dark: UInt) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}
extension UIColor { convenience init(hex: UInt) { self.init(red: CGFloat((hex >> 16) & 255)/255, green: CGFloat((hex >> 8) & 255)/255, blue: CGFloat(hex & 255)/255, alpha: 1) } }
extension Color { init(hex: UInt) { self.init(.sRGB, red: Double((hex >> 16) & 255)/255, green: Double((hex >> 8) & 255)/255, blue: Double(hex & 255)/255, opacity: 1) } }
