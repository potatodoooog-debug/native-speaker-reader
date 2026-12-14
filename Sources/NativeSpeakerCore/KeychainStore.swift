import Foundation
import Security

public enum KeychainError: Error, LocalizedError {
    case unexpectedStatus(OSStatus)
    case invalidData

    public var errorDescription: String? {
        switch self {
        case .unexpectedStatus(let status):
            "Keychain operation failed with status \(status)."
        case .invalidData:
            "The saved Keychain data is invalid."
        }
    }
}

public protocol KeychainStoring: Sendable {
    func save(_ value: String, account: String) throws
    func read(account: String) throws -> String?
    func delete(account: String) throws
}

public struct KeychainStore: KeychainStoring, Sendable {
    public let service: String

    public init(service: String = "NativeSpeakerReader") {
        self.service = service
    }

    public func save(_ value: String, account: String) throws {
        let data = Data(value.utf8)
        let query = baseQuery(account: account)
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)

        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainError.unexpectedStatus(addStatus)
            }
            return
        }

        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    public func read(account: String) throws -> String? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
        guard let data = result as? Data, let value = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        return value
    }

    public func delete(account: String) throws {
        let status = SecItemDelete(baseQuery(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    private func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
    }
}

public enum NativeSpeakerKeychainAccount {
    public static let openAIAPIKey = "openai-api-key"

    public static func apiKeyAccount(forPresetID presetID: String) -> String {
        let trimmed = presetID.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedID = AIProviderPreset.preset(id: trimmed)?.id ?? AIProviderPreset.custom.id
        return "api-key.\(resolvedID)"
    }

    public static func speechAPIKeyAccount(forEngineID engineID: String) -> String {
        let trimmed = engineID.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedID = SpeechEngineKind(rawValue: trimmed)?.rawValue ?? SpeechEngineKind.custom.rawValue
        return "speech-api-key.\(resolvedID)"
    }
}
