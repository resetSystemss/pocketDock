import Foundation
import Security

/// Guarda en el Keychain el token que entrega cada Mac al emparejarse (uno por Mac).
enum TokenStore {
    private static let service = "com.ikki.pocketdock.token"

    static func token(forMac macName: String) -> String? {
        var query = baseQuery(macName)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String, forMac macName: String) {
        let query = baseQuery(macName)
        SecItemDelete(query as CFDictionary)

        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func delete(forMac macName: String) {
        SecItemDelete(baseQuery(macName) as CFDictionary)
    }

    private static func baseQuery(_ macName: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: macName
        ]
    }
}
