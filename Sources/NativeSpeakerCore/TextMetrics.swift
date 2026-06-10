import Foundation

public struct TextMetrics: Codable, Equatable, Sendable {
    public var wordCount: Int
    public var characterCount: Int

    public init(wordCount: Int, characterCount: Int) {
        self.wordCount = wordCount
        self.characterCount = characterCount
    }

    public var formattedSummary: String {
        "\(wordCount) \(wordCount == 1 ? "word" : "words") · \(characterCount) \(characterCount == 1 ? "character" : "characters")"
    }

    public static func analyze(_ text: String) -> TextMetrics {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let separators = CharacterSet.alphanumerics
            .union(CharacterSet(charactersIn: "'’"))
            .inverted
        let words = trimmed
            .components(separatedBy: separators)
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'’")) }
            .filter { !$0.isEmpty }

        return TextMetrics(wordCount: words.count, characterCount: trimmed.count)
    }
}

public enum ReadingTextTitle {
    public static func suggestedTitle(from text: String, fallback: String = "Pasted Text", maxLength: Int = 60) -> String {
        let firstLine = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
        let collapsed = firstLine
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        guard !collapsed.isEmpty else {
            return fallback
        }

        if collapsed.count <= maxLength {
            return collapsed
        }

        return String(collapsed.prefix(maxLength)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
