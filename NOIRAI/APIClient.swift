import Foundation
import UIKit

struct ChatSessionItem: Identifiable, Codable {
    let id: String
    let title: String
    let updated_at: String
}

struct ChatMessageItem: Identifiable, Codable {
    let id: UUID
    let role: String
    let content: String
    let provider: String?
    let attachment_url: String?

    init(id: UUID = UUID(), role: String, content: String, provider: String? = nil, attachment_url: String? = nil) {
        self.id = id
        self.role = role
        self.content = content
        self.provider = provider
        self.attachment_url = attachment_url
    }
}

private enum NOIRClientError: LocalizedError {
    case invalidImageData
    case serverError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidImageData:
            return "تعذر تحويل الصورة إلى صيغة JPEG"
        case .serverError(_, let message):
            return message
        }
    }
}

final class NOIRAPIClient {
    static let shared = NOIRAPIClient()
    private init() {}

    let baseURL = "https://noir-agent.duckdns.org"
    let apiKey = "noir_live_d2afc19dbf2040139b3902498987a2f1"
    let userId = "owner"

    private func endpoint(_ path: String) throws -> URL {
        guard let url = URL(string: baseURL + path) else {
            throw URLError(.badURL)
        }
        return url
    }

    private func makeRequest(path: String, method: String = "GET", body: Data? = nil, contentType: String = "application/json") throws -> URLRequest {
        var req = URLRequest(url: try endpoint(path))
        req.httpMethod = method
        req.timeoutInterval = 180
        req.setValue(apiKey, forHTTPHeaderField: "X-API-Key")
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        return req
    }

    func fetchSessions() async throws -> [ChatSessionItem] {
        let req = try makeRequest(path: "/sessions?user_id=\(userId)")
        let (data, _) = try await URLSession.shared.data(for: req)
        struct Resp: Decodable { let sessions: [ChatSessionItem] }
        return try JSONDecoder().decode(Resp.self, from: data).sessions
    }

    func fetchMessages(sessionId: String) async throws -> [ChatMessageItem] {
        let req = try makeRequest(path: "/sessions/\(sessionId)")
        let (data, _) = try await URLSession.shared.data(for: req)
        struct RawMsg: Decodable { let role: String; let content: String; let model: String?; let attachment_url: String? }
        struct Resp: Decodable { let messages: [RawMsg] }
        let decoded = try JSONDecoder().decode(Resp.self, from: data).messages
        return decoded.map { ChatMessageItem(role: $0.role, content: $0.content, provider: $0.model, attachment_url: $0.attachment_url) }
    }

    func deleteSession(sessionId: String) async throws {
        let req = try makeRequest(path: "/sessions/\(sessionId)", method: "DELETE")
        _ = try await URLSession.shared.data(for: req)
    }

    func uploadImage(_ image: UIImage) async throws -> String {
        guard let jpegData = image.jpegData(compressionQuality: 0.82) else {
            throw NOIRClientError.invalidImageData
        }
        let boundary = "Boundary-\(UUID().uuidString)"
        var req = try makeRequest(path: "/upload", method: "POST", contentType: "multipart/form-data; boundary=\(boundary)")
        req.timeoutInterval = 90

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(jpegData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        req.httpBody = body

        let (data, _) = try await URLSession.shared.data(for: req)
        struct UploadResp: Decodable { let url_path: String }
        return try JSONDecoder().decode(UploadResp.self, from: data).url_path
    }

    func sendMessage(text: String, sessionId: String?, provider: String, imagePath: String?) async throws -> (String, String) {
        var payload: [String: Any] = [
            "user_id": userId,
            "message": text,
            "provider": provider
        ]
        if let sid = sessionId { payload["session_id"] = sid }
        if let img = imagePath { payload["image_path"] = img }

        let body = try JSONSerialization.data(withJSONObject: payload)
        let req = try makeRequest(path: "/chat", method: "POST", body: body)
        let (data, resp) = try await URLSession.shared.data(for: req)

        if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
            let errText = String(data: data, encoding: .utf8) ?? "خطأ من السيرفر"
            throw NOIRClientError.serverError(http.statusCode, errText)
        }

        struct ChatResp: Decodable { let session_id: String; let reply: String }
        let decoded = try JSONDecoder().decode(ChatResp.self, from: data)
        return (decoded.session_id, decoded.reply)
    }
}
