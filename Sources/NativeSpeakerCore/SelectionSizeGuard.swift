import Foundation

public struct SelectionSizeGuard: Sendable {
    public static let defaultMaximumCharacterCount = 4_000
    public static let defaultMaximumWordCount = 800

    public var maximumCharacterCount: Int
    public var maximumWordCount: Int

    public init(
        maximumCharacterCount: Int = Self.defaultMaximumCharacterCount,
        maximumWordCount: Int = Self.defaultMaximumWordCount
    ) {
        self.maximumCharacterCount = maximumCharacterCount
        self.maximumWordCount = maximumWordCount
    }

    public func result(for text: String) -> SelectionSizeGuardResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let characterCount = trimmed.count
        let wordCount = Self.wordCount(in: trimmed)
        return result(characterCount: characterCount, wordCount: wordCount)
    }

    public func result(characterCount: Int, wordCount: Int = 0) -> SelectionSizeGuardResult {
        SelectionSizeGuardResult(
            isTooLarge: characterCount > maximumCharacterCount || wordCount > maximumWordCount,
            characterCount: characterCount,
            wordCount: wordCount,
            maximumCharacterCount: maximumCharacterCount,
            maximumWordCount: maximumWordCount
        )
    }

    private static func wordCount(in text: String) -> Int {
        text
            .split { !$0.isLetter && !$0.isNumber && $0 != "'" }
            .count
    }
}

public struct SelectionSizeGuardResult: Equatable, Sendable {
    public var isTooLarge: Bool
    public var characterCount: Int
    public var wordCount: Int
    public var maximumCharacterCount: Int
    public var maximumWordCount: Int

    public init(
        isTooLarge: Bool,
        characterCount: Int,
        wordCount: Int,
        maximumCharacterCount: Int,
        maximumWordCount: Int
    ) {
        self.isTooLarge = isTooLarge
        self.characterCount = characterCount
        self.wordCount = wordCount
        self.maximumCharacterCount = maximumCharacterCount
        self.maximumWordCount = maximumWordCount
    }
}
