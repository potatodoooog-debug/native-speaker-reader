import Foundation

public struct ScreenshotTextCleaningResult: Equatable, Sendable {
    public var text: String
    public var originalLineCount: Int
    public var removedLineCount: Int
    public var detectedSocialScreenshot: Bool

    public init(
        text: String,
        originalLineCount: Int,
        removedLineCount: Int,
        detectedSocialScreenshot: Bool
    ) {
        self.text = text
        self.originalLineCount = originalLineCount
        self.removedLineCount = removedLineCount
        self.detectedSocialScreenshot = detectedSocialScreenshot
    }

    public var didClean: Bool {
        removedLineCount > 0
    }

    public var feedbackSummary: String? {
        guard didClean else {
            return nil
        }

        let lineLabel = removedLineCount == 1 ? "line" : "lines"
        if detectedSocialScreenshot {
            return "Cleaned \(removedLineCount) UI noise \(lineLabel)"
        }
        return "Cleaned \(removedLineCount) repeated OCR \(lineLabel)"
    }
}

public struct ScreenshotTextCleaner: Sendable {
    public init() {}

    public func clean(_ text: String) -> ScreenshotTextCleaningResult {
        let rawLines = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
        let normalizedLines = rawLines.map(Self.normalizedLine)
        let nonEmptyLines = normalizedLines.filter { !$0.isEmpty }
        let socialSignalCount = nonEmptyLines.filter(Self.isSocialSignalLine).count
        let videoPlatformSignalCount = nonEmptyLines.filter(Self.isVideoPlatformSignalLine).count
        let detectedVideoPlatformScreenshot = videoPlatformSignalCount >= 2
        let detectedSocialScreenshot = socialSignalCount >= 2 || detectedVideoPlatformScreenshot

        var keptLines: [String] = []
        var removedLineCount = 0
        var previousKeptLine: String?

        for line in normalizedLines {
            guard !line.isEmpty else {
                continue
            }
            if detectedSocialScreenshot,
               Self.isSocialNoiseLine(line)
                || (detectedVideoPlatformScreenshot && Self.isVideoPlatformNoiseLine(line)) {
                removedLineCount += 1
                continue
            }
            if let previousKeptLine, previousKeptLine.caseInsensitiveCompare(line) == .orderedSame {
                removedLineCount += 1
                continue
            }

            keptLines.append(line)
            previousKeptLine = line
        }

        let cleanedText = detectedVideoPlatformScreenshot
            ? keptLines.joined(separator: "\n")
            : detectedSocialScreenshot
            ? Self.rebuildSocialText(from: keptLines)
            : keptLines.joined(separator: "\n")
        let fallbackText = nonEmptyLines.joined(separator: "\n")
        let finalText = cleanedText.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)

        return ScreenshotTextCleaningResult(
            text: finalText.isEmpty ? fallbackText : finalText,
            originalLineCount: nonEmptyLines.count,
            removedLineCount: finalText.isEmpty ? 0 : removedLineCount,
            detectedSocialScreenshot: detectedSocialScreenshot
        )
    }

    private static func normalizedLine(_ line: String) -> String {
        line
            .replacingOccurrences(of: "\t", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isSocialSignalLine(_ line: String) -> Bool {
        let lowercased = line.lowercased()
        if socialLabels.contains(lowercased) || lowercased.hasPrefix("replying to @") {
            return true
        }
        if matches(line, #"^@[A-Za-z0-9_]{1,30}$"#) {
            return true
        }
        if matches(lowercased, #"^\d+([,.]\d+)?[kmb]?\s+(reposts?|quotes?|likes?|views?|bookmarks?|shares?|replies?)$"#) {
            return true
        }
        return false
    }

    private static func isVideoPlatformSignalLine(_ line: String) -> Bool {
        let lowercased = line.lowercased()
        if looksLikeHandleMetadataLine(line) {
            return true
        }
        if hashtagCount(line) >= 2 {
            return true
        }
        if lowercased.contains("subscribe here") || lowercased.contains("affiliate links") {
            return true
        }
        if lowercased.contains("watch ") && lowercased.contains("http") {
            return true
        }
        if lowercased.contains("season") && lowercased.contains("episode") {
            return true
        }
        return false
    }

    private static func isSocialNoiseLine(_ line: String) -> Bool {
        let lowercased = line.lowercased()
        if socialLabels.contains(lowercased) || socialPrefixLabels.contains(where: { lowercased.hasPrefix($0) }) {
            return true
        }
        if matches(line, #"^@[A-Za-z0-9_]{1,30}$"#) {
            return true
        }
        if matches(lowercased, #"^\d+([,.]\d+)?[kmb]?$"#) {
            return true
        }
        if matches(lowercased, #"^\d+([,.]\d+)?[kmb]?\s+(reposts?|quotes?|likes?|views?|bookmarks?|shares?|replies?)$"#) {
            return true
        }
        if matches(lowercased, #"^\d+\s*[smhdw]$"#) {
            return true
        }
        if matches(lowercased, #"^\d{1,2}:\d{2}\s*(am|pm)?$"#) {
            return true
        }
        if looksLikeDateMetadata(lowercased) {
            return true
        }
        if line.count <= 24, line.allSatisfy({ !$0.isLetter }) {
            return true
        }
        return false
    }

    private static func isVideoPlatformNoiseLine(_ line: String) -> Bool {
        if looksLikeHandleMetadataLine(line) {
            return true
        }
        if looksLikeAvatarInitialLine(line) {
            return true
        }
        if looksLikeShortOCRNoiseLine(line) {
            return true
        }
        return false
    }

    private static func rebuildSocialText(from lines: [String]) -> String {
        var paragraphs: [String] = []
        var currentParagraph = ""
        var previousLine = ""

        for line in lines {
            if currentParagraph.isEmpty {
                currentParagraph = line
            } else if shouldStartNewParagraph(previousLine: previousLine, nextLine: line) {
                paragraphs.append(currentParagraph)
                currentParagraph = line
            } else {
                currentParagraph += " \(line)"
            }
            previousLine = line
        }

        if !currentParagraph.isEmpty {
            paragraphs.append(currentParagraph)
        }

        return paragraphs.joined(separator: "\n\n")
    }

    private static func shouldStartNewParagraph(previousLine: String, nextLine: String) -> Bool {
        if looksLikeShortHeader(previousLine), wordCount(nextLine) >= 4 {
            return true
        }
        return false
    }

    private static func looksLikeShortHeader(_ line: String) -> Bool {
        let words = wordCount(line)
        guard (1...4).contains(words) else {
            return false
        }
        guard !line.contains(".") && !line.contains("?") && !line.contains("!") else {
            return false
        }
        return line.rangeOfCharacter(from: .letters) != nil
    }

    private static func looksLikeHandleMetadataLine(_ line: String) -> Bool {
        if matches(line, #"^\d+\s+@[A-Za-z0-9_-]{1,50}$"#) {
            return true
        }
        return matches(line, #"^@[A-Za-z0-9_-]{1,50}(\s+\S{1,12}){1,4}$"#)
    }

    private static func looksLikeAvatarInitialLine(_ line: String) -> Bool {
        guard line.count == 1, line.rangeOfCharacter(from: .letters) != nil else {
            return false
        }
        return line == line.uppercased() && line != "A" && line != "I"
    }

    private static func looksLikeShortOCRNoiseLine(_ line: String) -> Bool {
        guard line.count <= 16, wordCount(line) <= 4 else {
            return false
        }
        guard !line.contains("#"), !line.contains("@"), !line.contains("/"), !line.contains(":") else {
            return false
        }

        let characters = Array(line)
        let letterCount = characters.filter(\.isLetter).count
        let digitCount = characters.filter(\.isNumber).count
        let whitespaceCount = characters.filter(\.isWhitespace).count
        let symbolCount = characters.count - letterCount - digitCount - whitespaceCount
        let hasNonASCII = line.unicodeScalars.contains { $0.value > 127 }

        if hasNonASCII && digitCount + symbolCount >= max(2, letterCount) {
            return true
        }
        if symbolCount >= 2 && letterCount <= 4 {
            return true
        }
        if digitCount >= 2 && letterCount <= 2 && line.count <= 8 {
            return true
        }
        return false
    }

    private static func looksLikeDateMetadata(_ lowercasedLine: String) -> Bool {
        guard lowercasedLine.contains("·") || lowercasedLine.contains("*") else {
            return false
        }
        return monthFragments.contains { lowercasedLine.contains($0) }
    }

    private static func hashtagCount(_ line: String) -> Int {
        line
            .split(whereSeparator: { $0.isWhitespace })
            .filter { token in
                guard token.hasPrefix("#"), let firstCharacter = token.dropFirst().first else {
                    return false
                }
                return firstCharacter.isLetter || firstCharacter.isNumber
            }
            .count
    }

    private static func wordCount(_ line: String) -> Int {
        line.split(whereSeparator: { $0.isWhitespace }).count
    }

    private static func matches(_ line: String, _ pattern: String) -> Bool {
        line.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static let socialLabels: Set<String> = [
        "ad",
        "bookmarks",
        "communities",
        "copy link",
        "explore",
        "follow",
        "following",
        "for you",
        "grok",
        "home",
        "like",
        "likes",
        "messages",
        "more",
        "notifications",
        "post",
        "posts",
        "premium",
        "profile",
        "quote",
        "quotes",
        "reply",
        "replies",
        "repost",
        "reposts",
        "search",
        "share",
        "subscribe",
        "translate post",
        "verified",
        "view",
        "views",
        "x"
    ]

    private static let socialPrefixLabels: [String] = [
        "replying to @",
        "show more",
        "show this thread",
        "translate from",
        "what's happening"
    ]

    private static let monthFragments: [String] = [
        "jan",
        "feb",
        "mar",
        "apr",
        "may",
        "jun",
        "jul",
        "aug",
        "sep",
        "oct",
        "nov",
        "dec"
    ]
}
