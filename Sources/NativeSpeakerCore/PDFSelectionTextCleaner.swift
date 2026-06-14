import Foundation

public struct PDFSelectionTextCleaner: Sendable {
    public init() {}

    public func clean(_ text: String) -> String {
        var cleaned = text
        cleaned = replace(cleaned, pattern: #"(^|[\n\r"“])Tt(?=\b)"#, with: "$1It")
        cleaned = replace(cleaned, pattern: #"(^|[\n\r"“”])T(['’])m(?=\b)"#, with: "$1I$2m")
        cleaned = replace(cleaned, pattern: #"(^|[\n\r"“])T(?=\s+said\b)"#, with: "$1I")
        cleaned = replace(
            cleaned,
            pattern: #"(^|[\n\r"“])IT(?=\s+(?:mean|guess|think|thought|should|would|could|can|cannot|don't|didn't|was|am|just|had|have|want|wanted|need|needed|know|knew)\b)"#,
            with: "$1I"
        )
        cleaned = replace(cleaned, pattern: #"(?m)^[ \t]*a[ \t]*(?:\r\n|\n|\r)(?=["“”]I(?:t\b|['’]m\b|\s+said\b))"#, with: "")
        return cleaned
    }

    private func replace(_ text: String, pattern: String, with template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return text
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: template)
    }
}
