import Foundation

public enum OfflineSpeechTextNormalizer {
    private struct InterjectionRule {
        let regex: NSRegularExpression
        let replacement: String
    }

    private static let interjectionRules: [InterjectionRule] = {
        let specs: [(String, String)] = [
            (#"\b(?:o+h{2,}|o{3,}h+)\b"#, "oh"),
            (#"\b(?:a+h{2,}|a{3,}h+)\b"#, "ah"),
            (#"\b(?:u+h{2,}|u{3,}h+)\b"#, "uh"),
            (#"\b(?:u+m{2,}|u{3,}m+)\b"#, "um"),
            (#"\bh+m{3,}\b"#, "hmm"),
            (#"\bs+h{3,}\b"#, "shh"),
            (#"\bn+o{3,}\b"#, "no"),
            (#"\bs+o{3,}\b"#, "so"),
            (#"\b(?:y+e{2,}s{2,}|y+e+s{3,}|y+e{3,}s+)\b"#, "yes"),
            (#"\b(?:w+o{3,}w+|w+o+w{3,})\b"#, "wow"),
            (#"\b(?:w+h?o+a{2,}h*|w+h?o{3,}a+h*)\b"#, "whoa")
        ]
        return specs.compactMap { pattern, replacement in
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                return nil
            }
            return InterjectionRule(regex: regex, replacement: replacement)
        }
    }()

    private static let tokenRegex = try? NSRegularExpression(pattern: #"\b[A-Za-z]+\b"#, options: [])
    private static let repeatedRunRegex = try? NSRegularExpression(pattern: #"([A-Za-z])\1{2,}"#, options: [])

    public static func normalize(_ text: String) -> String {
        var result = text

        for rule in interjectionRules {
            result = replacingMatches(in: result, using: rule.regex) { matched in
                applyCasing(from: matched, to: rule.replacement)
            }
        }

        if let tokenRegex, let repeatedRunRegex {
            result = replacingMatches(in: result, using: tokenRegex) { token in
                if token.lowercased() == "www" || token == "III" {
                    return token
                }
                let nsRange = NSRange(token.startIndex..<token.endIndex, in: token)
                guard repeatedRunRegex.firstMatch(in: token, range: nsRange) != nil else {
                    return token
                }
                return repeatedRunRegex.stringByReplacingMatches(in: token, range: nsRange, withTemplate: "$1")
            }
        }

        return result
    }

    private static func replacingMatches(
        in text: String,
        using regex: NSRegularExpression,
        transform: (String) -> String
    ) -> String {
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        guard !matches.isEmpty else {
            return text
        }

        let mutable = NSMutableString(string: text)
        for match in matches.reversed() {
            let matched = nsText.substring(with: match.range)
            mutable.replaceCharacters(in: match.range, with: transform(matched))
        }
        return mutable as String
    }

    private static func applyCasing(from original: String, to replacement: String) -> String {
        let isAllUpper = original == original.uppercased() && original != original.lowercased()
        if isAllUpper || original.first?.isUppercase == true {
            return replacement.prefix(1).uppercased() + replacement.dropFirst()
        }
        return replacement.lowercased()
    }
}
