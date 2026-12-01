
import Foundation
import SwiftUI

@MainActor
final class ChatViewModel: ObservableObject {
    @Published private(set) var sessions: [ChatSession] = []
    @Published var selectedSessionID: String?
    @Published private(set) var isSending = false

    @Published var notice = ""

    var selectedSession: ChatSession? {
        sessions.first { $0.id == selectedSessionID }
    }

    func createSession() {
        let session = ChatSession()

        sessions.insert(session, at: 0)
        selectedSessionID = session.id
        notice = ""
    }

    func selectSession(_ id: String) {
        selectedSessionID = id
        notice = ""
    }

    func deleteSession(_ id: String) {
        sessions.removeAll { $0.id == id }

        if selectedSessionID == id {
            selectedSessionID = sessions.first?.id
        }
    }

    func sendMessage(_ text: String) {
        guard !isSending else { return }

        let value = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !value.isEmpty else { return }

        if selectedSessionID == nil {
            createSession()
        }

        guard let index = sessions.firstIndex(
            where: { $0.id == selectedSessionID }
        ) else {
            return
        }

        let message = ChatMessage(
            role: .user,
            content: value
        )

        sessions[index].messages.append(message)
        sessions[index].updatedAt = Date()

        if sessions[index].messages.count == 1 {
            sessions[index].title = String(value.prefix(35))
        }

        sessions.sort {
            $0.updatedAt > $1.updatedAt
        }

        notice = "تمت إضافة رسالتك. ربط الإرسال بالسيرفر قيد التجهيز."
    }
}
