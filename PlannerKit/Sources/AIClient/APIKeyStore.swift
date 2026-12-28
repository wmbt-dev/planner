import Foundation
import Security

/// The user's API key. It lives in the Keychain and nowhere else: not in the defaults, not in a log.
/// iCloud Keychain carries it to the user's other devices, so it is typed once.
public enum APIKeyStore {
    /// The entry of earlier versions, which stayed on the device it was typed on.
    private static var localQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "me.wmbt.Planner.ai",
            kSecAttrAccount as String: "claude-api-key",
        ]
    }

    private static var query: [String: Any] {
        localQuery.merging([
            kSecAttrSynchronizable as String: true,
            // The Mac syncs only what is in this keychain, the one iOS has.
            kSecUseDataProtectionKeychain as String: true,
        ]) { $1 }
    }

    /// The saved key, or `nil` when there is none.
    public static func read() -> String? {
        var item: CFTypeRef?
        let found = SecItemCopyMatching(query.merging([kSecReturnData as String: true]) { $1 } as CFDictionary, &item)
        guard found == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    /// Replaces the saved key with `key`; an empty one only removes it.
    public static func save(_ key: String) throws {
        SecItemDelete(query as CFDictionary)
        SecItemDelete(localQuery as CFDictionary)
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        let item = query.merging([kSecValueData as String: Data(trimmed.utf8)]) { $1 }
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}
