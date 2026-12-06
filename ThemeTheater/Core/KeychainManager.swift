import Foundation
import Security

enum KeychainError: Error {
    case unexpectedStatus(OSStatus)
    case notFound
}

/// Minimal, hardened Keychain wrapper. All keys are stored with
/// kSecAttrAccessibleWhenUnlockedThisDeviceOnly (never syncs, never migrates).
final class KeychainManager {

    static let shared = KeychainManager()
    private let service = "com.local.tijian.secure"

    private init() {}

    private func baseQuery(_ key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
    }

    func save(_ data: Data, for key: String) throws {
        var q = baseQuery(key)
        q[kSecValueData as String] = data

        let status = SecItemAdd(q as CFDictionary, nil)
        if status == errSecDuplicateItem {
            let attrs: [String: Any] = [kSecValueData as String: data]
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: key,
            ]
            let u = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
            guard u == errSecSuccess else { throw KeychainError.unexpectedStatus(u) }
        } else if status != errSecSuccess {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    func load(_ key: String) throws -> Data? {
        var q = baseQuery(key)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.unexpectedStatus(status) }
        return item as? Data
    }

    func delete(_ key: String) throws {
        let q = baseQuery(key)
        let status = SecItemDelete(q as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    func exists(_ key: String) -> Bool {
        var q = baseQuery(key)
        q[kSecReturnData as String] = false
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        return SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess
    }
}
