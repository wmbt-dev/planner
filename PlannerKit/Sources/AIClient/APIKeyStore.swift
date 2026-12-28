import Foundation
import Security

/// The user's API keys, one for each provider. A key lives in the Keychain and nowhere else: not in the
/// defaults, not in a log.
/// iCloud Keychain carries it to the user's other devices, so it is typed once.
public enum APIKeyStore {
    /// The entry of earlier versions, which stayed on the device it was typed on.
    private static func localQuery(_ provider: AIProvider) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "me.wmbt.Planner.ai",
            kSecAttrAccount as String: "\(provider.rawValue)-api-key",
        ]
    }

    private static func query(_ provider: AIProvider) -> [String: Any] {
        localQuery(provider).merging([
            kSecAttrSynchronizable as String: true,
            // The Mac syncs only what is in this keychain, the one iOS has.
            kSecUseDataProtectionKeychain as String: true,
        ]) { $1 }
    }

    /// The saved key of `provider`, or `nil` when there is none.
    public static func read(for provider: AIProvider) -> String? {
        var item: CFTypeRef?
        let found = SecItemCopyMatching(
            query(provider).merging([kSecReturnData as String: true]) { $1 } as CFDictionary,
            &item
        )
        guard found == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    /// Replaces the saved key of `provider` with `key`; an empty one only removes it.
    public static func save(_ key: String, for provider: AIProvider) throws {
        SecItemDelete(query(provider) as CFDictionary)
        SecItemDelete(localQuery(provider) as CFDictionary)
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        let item = query(provider).merging([kSecValueData as String: Data(trimmed.utf8)]) { $1 }
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}
