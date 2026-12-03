import Foundation
import Security

enum SecureTokenStore {

    private static let service = "com.noir.ai.authentication"

    private static let accessAccount = "access_token"
    private static let refreshAccount = "refresh_token"

    // MARK: - Save Token

    private static func save(
        _ token: String,
        account: String
    ) throws {

        let data = Data(token.utf8)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String:
                kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let status = SecItemUpdate(
            query as CFDictionary,
            attributes as CFDictionary
        )

        if status == errSecItemNotFound {

            var newItem = query

            attributes.forEach {
                newItem[$0.key] = $0.value
            }

            let addStatus = SecItemAdd(
                newItem as CFDictionary,
                nil
            )

            guard addStatus == errSecSuccess else {
                throw KeychainError.operationFailed(addStatus)
            }

        } else if status != errSecSuccess {
            throw KeychainError.operationFailed(status)
        }
    }

    // MARK: - Read Token

    private static func read(account: String) -> String? {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        guard status == errSecSuccess,
              let data = result as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    // MARK: - Delete Token

    private static func delete(account: String) throws {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess ||
              status == errSecItemNotFound else {
            throw KeychainError.operationFailed(status)
        }
    }

    // MARK: - Access Token

    static func saveAccessToken(_ token: String) throws {
        try save(token, account: accessAccount)
    }

    static func readAccessToken() -> String? {
        read(account: accessAccount)
    }

    static func deleteAccessToken() throws {
        try delete(account: accessAccount)
    }

    // MARK: - Refresh Token

    static func saveRefreshToken(_ token: String) throws {
        try save(token, account: refreshAccount)
    }

    static func readRefreshToken() -> String? {
        read(account: refreshAccount)
    }

    static func deleteRefreshToken() throws {
        try delete(account: refreshAccount)
    }

    // MARK: - Save Both

    static func saveSession(
        accessToken: String,
        refreshToken: String
    ) throws {

        try saveAccessToken(accessToken)

        do {
            try saveRefreshToken(refreshToken)
        } catch {
            try? deleteAccessToken()
            throw error
        }
    }

    // MARK: - Delete Both

    static func deleteSession() throws {

        try deleteAccessToken()
        try deleteRefreshToken()
    }

    // MARK: - Backward Compatibility

    static func save(_ token: String) throws {
        try saveAccessToken(token)
    }

    static func read() -> String? {
        readAccessToken()
    }

    static func delete() throws {
        try deleteSession()
    }
}

enum KeychainError: Error {
    case operationFailed(OSStatus)
}
