
import Foundation

struct ServerHealth: Decodable {
    let status: String
    let brand: String
    let model: String
}

enum APIError: LocalizedError {
    case invalidResponse
    case serverError(Int)
    case serverMessage(String)
    case connectionFailed
    case unauthorized

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "استجابة غير صحيحة من السيرفر"
        case .serverError(let code):
            return "خطأ من السيرفر: \(code)"
        case .serverMessage(let message):
            return message
        case .connectionFailed:
            return "تعذر الاتصال بالسيرفر"
        case .unauthorized:
            return "انتهت الجلسة، سجل الدخول مجددًا"
        }
    }
}

final class APIClient {

    static let shared = APIClient()

    private init() {}

    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    // MARK: - Network Request

    private func send<Response: Decodable>(
        path: String,
        method: String = "POST",
        body: Data? = nil,
        token: String? = nil
    ) async throws -> Response {

        let url = APIConfig.baseURL.appendingPathComponent(path)

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = APIConfig.requestTimeout

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        if let body {
            request.httpBody = body
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )
        }

        if let token {
            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )
        }

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {

                if httpResponse.statusCode == 401 {
                    throw APIError.unauthorized
                }

                if let apiError = try? decoder.decode(
                    APIErrorResponse.self,
                    from: data
                ) {
                    throw APIError.serverMessage(apiError.detail)
                }

                throw APIError.serverError(httpResponse.statusCode)
            }

            return try decoder.decode(Response.self, from: data)

        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.connectionFailed
        }
    }

    private func encode<T: Encodable>(_ value: T) throws -> Data {
        try encoder.encode(value)
    }

    // MARK: - Health

    func checkHealth() async throws -> ServerHealth {
        try await send(
            path: "health",
            method: "GET"
        )
    }

    // MARK: - Register

    func register(
        email: String,
        password: String
    ) async throws -> RegisterResponse {

        let body = RegisterRequest(
            email: email,
            password: password
        )

        return try await send(
            path: "auth/register",
            body: encode(body)
        )
    }

    // MARK: - Verify Email

    func verifyEmail(
        email: String,
        code: String
    ) async throws -> AuthResponse {

        let body = VerifyEmailRequest(
            email: email,
            code: code
        )

        return try await send(
            path: "auth/verify-email",
            body: encode(body)
        )
    }

    // MARK: - Resend Code

    func resendCode(
        email: String
    ) async throws -> AuthMessageResponse {

        let body = EmailRequest(email: email)

        return try await send(
            path: "auth/resend-code",
            body: encode(body)
        )
    }

    // MARK: - Login

    func login(
        email: String,
        password: String
    ) async throws -> AuthResponse {

        let body = LoginRequest(
            email: email,
            password: password
        )

        return try await send(
            path: "auth/login",
            body: encode(body)
        )
    }

    // MARK: - Refresh

    func refresh(
        refreshToken: String
    ) async throws -> AuthResponse {

        let body = RefreshRequest(
            refreshToken: refreshToken
        )

        return try await send(
            path: "auth/refresh",
            body: encode(body)
        )
    }

    // MARK: - Logout

    func logout(
        refreshToken: String
    ) async throws -> AuthMessageResponse {

        let body = LogoutRequest(
            refreshToken: refreshToken
        )

        return try await send(
            path: "auth/logout",
            body: encode(body)
        )
    }

    // MARK: - Current User

    func currentUser(
        accessToken: String
    ) async throws -> AuthUserResponse {

        return try await send(
            path: "auth/me",
            method: "GET",
            token: accessToken
        )
    }
}
