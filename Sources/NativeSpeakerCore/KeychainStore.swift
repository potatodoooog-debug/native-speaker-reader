import Foundation
import Security

public enum KeychainError: Error, LocalizedError, Equatable, Sendable {
    case unexpectedStatus(OSStatus)
    case invalidData

    public var isAuthorizationDenied: Bool {
        switch self {
        case .unexpectedStatus(let status):
            status == errSecAuthFailed
                || status == errSecUserCanceled
                || status == errSecInteractionNotAllowed
        case .invalidData:
            false
        }
    }

    public static func isAccessDenied(_ error: any Error) -> Bool {
        (error as? KeychainError)?.isAuthorizationDenied == true
    }

    public var errorDescription: String? {
        switch self {
        case .unexpectedStatus(let status):
            if isAuthorizationDenied {
                return "Keychain access was not authorized (status \(status))."
            }
            return "Keychain operation failed with status \(status)."
        case .invalidData:
            return "The saved Keychain data is invalid."
        }
    }
}

public protocol KeychainStoring: Sendable {
    func save(_ value: String, account: String) throws
    func read(account: String) throws -> String?
    func delete(account: String) throws
    func containsItem(account: String) throws -> Bool
}

public struct KeychainStore: KeychainStoring, Sendable {
    public let service: String

    public init(service: String = "NativeSpeakerReader") {
        self.service = service
    }

    public func save(_ value: String, account: String) throws {
        if account == NativeSpeakerKeychainAccount.consolidatedVaultV1 {
            try replace(value, account: account)
            return
        }

        let data = Data(value.utf8)
        let query = lookupQuery(account: account)
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)

        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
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

    public func replace(_ value: String, account: String) throws {
        let data = Data(value.utf8)
        let query = lookupQuery(account: account)
        let deleteStatus = SecItemDelete(query as CFDictionary)

        if deleteStatus != errSecSuccess && deleteStatus != errSecItemNotFound {
            let update: [String: Any] = [kSecValueData as String: data]
            let updateStatus = SecItemUpdate(query as CFDictionary, update as CFDictionary)
            guard updateStatus == errSecSuccess else {
                throw KeychainError.unexpectedStatus(updateStatus)
            }
            return
        }

        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        guard addStatus == errSecSuccess else {
            throw KeychainError.unexpectedStatus(addStatus)
        }
    }

    public func read(account: String) throws -> String? {
        var query = lookupQuery(account: account)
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
        let status = SecItemDelete(lookupQuery(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    public func containsItem(account: String) throws -> Bool {
        var query = lookupQuery(account: account)
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecReturnAttributes as String] = true

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return false
        }
        if status == errSecSuccess {
            return true
        }
        throw KeychainError.unexpectedStatus(status)
    }

    private func lookupQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}

public enum NativeSpeakerKeychainAccount {
    public static let consolidatedVaultV1 = "api-keys-vault.v1"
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
