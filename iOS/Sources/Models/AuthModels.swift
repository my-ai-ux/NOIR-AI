import Foundation

// MARK: - Registration

struct RegisterRequest: Encodable {
    let email: String
    let password: String
}

// MARK: - Login

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

// MARK: - Email Verification

struct VerifyEmailRequest: Encodable {
    let email: String
    let code: String
}

// MARK: - Resend Verification Code

struct EmailRequest: Encodable {
    let email: String
}

// MARK: - Token Refresh

struct RefreshRequest: Encodable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

// MARK: - Logout

struct LogoutRequest: Encodable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

// MARK: - Authentication Response

struct AuthResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let tokenType: String
    let expiresIn: Int
    let email: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case email
    }
}

// MARK: - Registration Response

struct RegisterResponse: Decodable {
    let success: Bool
    let message: String
    let email: String
}

// MARK: - General API Response

struct AuthMessageResponse: Decodable {
    let success: Bool
    let message: String
}

// MARK: - Current Account

struct AuthUserResponse: Decodable {
    let id: String
    let email: String
    let emailVerified: Bool
    let createdAt: Int

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case emailVerified = "email_verified"
        case createdAt = "created_at"
    }
}

// MARK: - API Error

struct APIErrorResponse: Decodable {
    let detail: String
}
