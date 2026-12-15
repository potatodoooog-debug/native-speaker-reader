import Foundation

public enum ExplanationResultParser {
    public static func parseResponsesData(_ data: Data) throws -> ExplanationResult {
        let text = try parsePlainTextFromResponsesData(data)
        return try parseGeneratedText(text)
    }

    public static func parsePlainTextFromResponsesData(_ data: Data) throws -> String {
        let envelope: OpenAIResponsesResponseEnvelope
        do {
            envelope = try JSONDecoder().decode(OpenAIResponsesResponseEnvelope.self, from: data)
        } catch {
            throw AIClientError.invalidResponse
        }

        let text = stripLeadingThinkingBlocks(envelope.outputText)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw AIClientError.invalidResponse
        }
        return text
    }

    public static func parseGeneratedText(_ text: String) throws -> ExplanationResult {
        let trimmed = stripLeadingThinkingBlocks(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AIClientError.invalidResponse
        }

        for candidate in jsonCandidates(from: trimmed) {
            guard let data = candidate.data(using: .utf8),
                  let parsed = try? JSONDecoder().decode(ExplanationResult.self, from: data) else {
                continue
            }
            return parsed
        }

        return ExplanationResult(
            chineseExplanation: trimmed,
            grammarAnalysis: "AI returned prose instead of structured JSON.",
            usageScenarios: [],
            keyPhrases: [],
            naturalExpressionNotes: ""
        )
    }

    private static func jsonCandidates(from text: String) -> [String] {
        var candidates = [text, stripFencedCode(from: text)]

        if let object = firstJSONObject(in: text) {
            candidates.append(object)
        }

        var seen: Set<String> = []
        return candidates.filter { candidate in
            let normalized = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !normalized.isEmpty, !seen.contains(normalized) else {
                return false
            }
            seen.insert(normalized)
            return true
        }
    }

    private static func stripFencedCode(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("```") else {
            return trimmed
        }

        var lines = trimmed.components(separatedBy: .newlines)
        if lines.first?.hasPrefix("```") == true {
            lines.removeFirst()
        }
        if lines.last?.hasPrefix("```") == true {
            lines.removeLast()
        }
        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func stripLeadingThinkingBlocks(_ text: String) -> String {
        let pattern = #"(?is)<think>.*?</think>"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return text
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let stripped = regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return stripped.isEmpty ? text : stripped
    }

    private static func firstJSONObject(in text: String) -> String? {
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}"),
              start <= end else {
            return nil
        }
        return String(text[start...end])
    }
}

private struct OpenAIResponsesResponseEnvelope: Decodable {
    let output: [OutputItem]?
    let topLevelOutputText: String?

    var outputTextValue: String {
        outputTextCandidates.joined(separator: "\n")
    }

    var outputTextCandidates: [String] {
        var values: [String] = []
        if let topLevelOutputText {
            values.append(topLevelOutputText)
        }
        values.append(contentsOf: output?.flatMap(\.textCandidates) ?? [])
        return values
    }

    var outputText: String {
        outputTextValue
    }

    enum CodingKeys: String, CodingKey {
        case output
        case topLevelOutputText = "output_text"
    }

    struct OutputItem: Decodable {
        let content: [ContentItem]?
        let text: String?

        var textCandidates: [String] {
            var values: [String] = []
            if let text {
                values.append(text)
            }
            values.append(contentsOf: content?.compactMap(\.text) ?? [])
            return values
        }
    }

    struct ContentItem: Decodable {
        let text: String?
    }
}
