import Foundation

public enum APIKeyDraftPolicy {
    public static func replacementKey(from draft: String) -> String? {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
