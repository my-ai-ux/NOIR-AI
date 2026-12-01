
import Foundation
import SwiftUI

@MainActor
final class AuthState: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var email: String?

    init() {
        restoreSession()
    }

    func restoreSession() {
        if SecureTokenStore.read() != nil {
            isAuthenticated = true
        } else {
            isAuthenticated = false
            email = nil
        }
    }

    func saveSession(token: String, email: String) throws {
        try SecureTokenStore.save(token)

        self.email = email
        self.isAuthenticated = true
    }

    func signOut() {
        do {
            try SecureTokenStore.delete()
        } catch {
            print("NOIR AI: Failed to clear session.")
        }

        email = nil
        isAuthenticated = false
    }
}
