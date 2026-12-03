import Foundation
import SwiftUI

@MainActor
final class AuthViewModel: ObservableObject {

    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var verificationCode = ""

    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var infoMessage = ""

    @Published private(set) var requiresEmailVerification = false
    @Published private(set) var isAuthenticated = false

    private let authState = AuthState.shared

    // MARK: - Validation

    var isEmailValid: Bool {
        email.contains("@") &&
        email.split(separator: "@").count == 2 &&
        email.contains(".")
    }

    var canLogin: Bool {
        isEmailValid && password.count >= 8 && !isLoading
    }

    var canRegister: Bool {
        canLogin &&
        confirmPassword == password &&
        !isLoading
    }

    // MARK: - Login Validation

    func validateLogin() -> Bool {
        errorMessage = ""
        infoMessage = ""

        guard isEmailValid else {
            errorMessage = "أدخل بريدًا إلكترونيًا صحيحًا"
            return false
        }

        guard password.count >= 8 else {
            errorMessage = "كلمة المرور يجب أن تكون 8 أحرف على الأقل"
            return false
        }

        return true
    }

    // MARK: - Registration Validation

    func validateRegistration() -> Bool {
        errorMessage = ""
        infoMessage = ""

        guard isEmailValid else {
            errorMessage = "أدخل بريدًا إلكترونيًا صحيحًا"
            return false
        }

        guard password.count >= 8 else {
            errorMessage = "كلمة المرور يجب أن تكون 8 أحرف على الأقل"
            return false
        }

        guard password == confirmPassword else {
            errorMessage = "كلمتا المرور غير متطابقتين"
            return false
        }

        return true
    }

    // MARK: - Login

    func login() async -> Bool {

        guard validateLogin() else {
            return false
        }

        isLoading = true
        errorMessage = ""
        infoMessage = ""

        defer {
            isLoading = false
        }

        do {
            let response = try await APIClient.shared.login(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )

            try authState.saveSession(
                accessToken: response.accessToken,
                refreshToken: response.refreshToken,
                email: response.email
            )

            isAuthenticated = true
            infoMessage = "تم تسجيل الدخول بنجاح"

            return true

        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Register

    func register() async -> Bool {

        guard validateRegistration() else {
            return false
        }

        isLoading = true
        errorMessage = ""
        infoMessage = ""

        defer {
            isLoading = false
        }

        do {
            let response = try await APIClient.shared.register(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )

            requiresEmailVerification = true
            infoMessage = response.message

            return true

        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Verify Email

    func verifyEmail() async -> Bool {

        errorMessage = ""
        infoMessage = ""

        guard isEmailValid else {
            errorMessage = "أدخل بريدًا إلكترونيًا صحيحًا"
            return false
        }

        guard verificationCode.count == 6,
              verificationCode.allSatisfy(\.isNumber) else {
            errorMessage = "أدخل رمز التحقق المكوّن من 6 أرقام"
            return false
        }

        isLoading = true
        defer {
            isLoading = false
        }

        do {
            let response = try await APIClient.shared.verifyEmail(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                code: verificationCode
            )

            try authState.saveSession(
                accessToken: response.accessToken,
                refreshToken: response.refreshToken,
                email: response.email
            )

            isAuthenticated = true
            requiresEmailVerification = false
            infoMessage = "تم تأكيد البريد الإلكتروني بنجاح"

            return true

        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Resend Code

    func resendVerificationCode() async -> Bool {

        isLoading = true
        errorMessage = ""
        infoMessage = ""

        defer {
            isLoading = false
        }

        do {
            let response = try await APIClient.shared.resendCode(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines)
            )

            infoMessage = response.message
            return true

        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Logout

    func logout() async {

        let refreshToken = SecureTokenStore.readRefreshToken()

        if let refreshToken {
            do {
                _ = try await APIClient.shared.logout(
                    refreshToken: refreshToken
                )
            } catch {
                print("NOIR AI: Remote logout failed.")
            }
        }

        authState.signOut()
        isAuthenticated = false
        requiresEmailVerification = false
        password = ""
        confirmPassword = ""
        verificationCode = ""
    }
}
