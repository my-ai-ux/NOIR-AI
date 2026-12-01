
import Foundation

struct ServerHealth: Decodable {
    let status: String
    let brand: String
    let model: String
}

enum APIError: LocalizedError {
    case invalidResponse
    case serverError(Int)
    case connectionFailed

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "استجابة غير صحيحة من السيرفر"
        case .serverError(let code):
            return "خطأ من السيرفر: \(code)"
        case .connectionFailed:
            return "تعذر الاتصال بالسيرفر"
        }
    }
}

final class APIClient {
    static let shared = APIClient()

    private init() {}

    func checkHealth() async throws -> ServerHealth {
        let url = APIConfig.baseURL.appendingPathComponent("health")

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = APIConfig.requestTimeout

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw APIError.serverError(httpResponse.statusCode)
            }

            return try JSONDecoder().decode(
                ServerHealth.self,
                from: data
            )
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.connectionFailed
        }
    }
}
