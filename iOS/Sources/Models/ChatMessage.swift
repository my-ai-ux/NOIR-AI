
import Foundation

struct ChatMessage: Identifiable, Codable, Hashable {
    let id: String
    let role: MessageRole
    var content: String
    let createdAt: Date
    var attachmentURL: String?

    init(
        id: String = UUID().uuidString,
        role: MessageRole,
        content: String,
        createdAt: Date = Date(),
        attachmentURL: String? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
        self.attachmentURL = attachmentURL
    }
}

enum MessageRole: String, Codable {
    case user
    case assistant
    case system
}
