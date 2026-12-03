import Foundation
import SwiftUI

@MainActor
final class AuthState: ObservableObject {

    static let shared = AuthState()

    @Published private(set) var isAuthenticated = false
    @Published private(set) var email: String?
    @Published private(set) var isRefreshing = false

    init() {
        restoreSession()
    }

    // MARK: - Restore Session

    func restoreSession() {

        let accessToken = SecureTokenStore.readAccessToken()
        let refreshToken = SecureTokenStore.readRefreshToken()

        if accessToken != nil && refreshToken != nil {
            isAuthenticated = true
        } else {
            clearLocalSession()
        }
    }

    // MARK: - Save Session

    func saveSession(
        accessToken: String,
        refreshToken: String,
        email: String
    ) throws {

        try SecureTokenStore.saveSession(
            accessToken: accessToken,
            refreshToken: refreshToken
        )

        self.email = email
        self.isAuthenticated = true
    }

    // MARK: - Backward Compatibility

    func saveSession(token: String, email: String) throws {

        try SecureTokenStore.save(token)

        self.email = email
        self.isAuthenticated = true
    }

    // MARK: - Refresh Session

    func refreshSession() async throws {

        guard !isRefreshing else {
            return
        }

        guard let refreshToken = SecureTokenStore.readRefreshToken() else {
            signOut()
            throw APIError.unauthorized
        }

        isRefreshing = true
        defer {
            isRefreshing = false
        }

        do {
            let response = try await APIClient.shared.refresh(
                refreshToken: refreshToken
            )

            try saveSession(
                accessToken: response.accessToken,
                refreshToken: response.refreshToken,
                email: response.email
            )

        } catch {
            signOut()
            throw error
        }
    }

    // MARK: - Sign Out

    func signOut() {

        do {
            try SecureTokenStore.deleteSession()
        } catch {
            print("NOIR AI: Failed to clear session.")
        }

        clearLocalSession()
    }

    // MARK: - Clear State

    private func clearLocalSession() {
        email = nil
        isAuthenticated = false
    }
}
