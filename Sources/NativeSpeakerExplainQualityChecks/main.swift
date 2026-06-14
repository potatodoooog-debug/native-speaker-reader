import Foundation
import NativeSpeakerCore

@main
struct NativeSpeakerExplainQualityChecks {
    static func main() async throws {
        let client = PreviewAIClient()
        var failures: [QualityFailure] = []

        for sample in samples {
            do {
                let result = try await client.explain(sample.request, apiKey: "")
                try evaluate(result, for: sample)
                print("PASS \(sample.id): \(sample.title)")
            } catch {
                failures.append(QualityFailure(sample: sample, error: error))
                print("FAIL \(sample.id): \(sample.title) - \(error.localizedDescription)")
            }
        }

        guard failures.isEmpty else {
            print("")
            print("Explain quality checks failed: \(failures.count)")
            for failure in failures {
                print("- \(failure.sample.id): \(failure.error.localizedDescription)")
            }
            Foundation.exit(1)
        }

        print("NativeSpeakerExplainQualityChecks passed. Samples: \(samples.count).")
    }

    private static func evaluate(_ result: ExplanationResult, for sample: QualitySample) throws {
        try check(!result.chineseExplanation.trimmed.isEmpty, "\(sample.id) chineseExplanation was empty.")
        try check(!result.grammarAnalysis.trimmed.isEmpty, "\(sample.id) grammarAnalysis was empty.")
        try check(!result.naturalExpressionNotes.trimmed.isEmpty, "\(sample.id) naturalExpressionNotes was empty.")
        try check(result.usageScenarios.count >= 2, "\(sample.id) should include at least two usage scenarios.")
        try check((2...5).contains(result.keyPhrases.count), "\(sample.id) should include 2-5 key phrases.")

        let combined = result.combinedSearchText
        for phrase in sample.requiredSelectionPhrases {
            try check(
                combined.containsIgnoringCaseAndPunctuation(phrase),
                "\(sample.id) did not refer to required phrase: \(phrase)."
            )
        }

        try check(
            result.chineseExplanation.containsAny(of: ["上下文", "语境", "语气", "态度", "真正", "潜台词", "含义"]),
            "\(sample.id) explanation should include a context or tone signal."
        )
        try check(
            result.grammarAnalysis.containsAny(of: ["主干", "短语", "从句", "语法", "结构", "修饰", "时态"]),
            "\(sample.id) grammar analysis should include a grammar signal."
        )
        try check(
            result.naturalExpressionNotes.containsAny(of: ["自然", "正式", "口语", "委婉", "常见误区", "误解", "语域"]),
            "\(sample.id) natural expression notes should include register or learner-risk guidance."
        )

        let selected = sample.request.selectedText.trimmed
        try check(
            result.keyPhrases.contains { selected.containsIgnoringCaseAndPunctuation($0) || $0.containsIgnoringCaseAndPunctuation(selected) },
            "\(sample.id) key phrases should come from the selected text."
        )
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw QualityCheckError(message)
        }
    }
}

private struct QualitySample {
    let id: String
    let title: String
    let request: LookupRequest
    let requiredSelectionPhrases: [String]
}

private struct QualityFailure {
    let sample: QualitySample
    let error: Error
}

private struct QualityCheckError: Error, LocalizedError {
    let message: String

    init(_ message: String) {
        self.message = message
    }

    var errorDescription: String? {
        message
    }
}

private let samples: [QualitySample] = [
    QualitySample(
        id: "idiom-context",
        title: "Idiomatic meaning in context",
        request: LookupRequest(
            selectedText: "That meeting was a lot.",
            surroundingContext: "Maya closed her laptop and sighed. That meeting was a lot. She needed a minute before answering any more messages.",
            documentKind: .text
        ),
        requiredSelectionPhrases: ["That", "meeting", "was"]
    ),
    QualitySample(
        id: "hedged-tone",
        title: "Hedged tone and implied meaning",
        request: LookupRequest(
            selectedText: "I wouldn't say it's impossible.",
            surroundingContext: "When asked whether the deadline could be moved, the manager paused and said, \"I wouldn't say it's impossible.\"",
            documentKind: .text
        ),
        requiredSelectionPhrases: ["wouldn’t", "impossible"]
    ),
    QualitySample(
        id: "discourse-link",
        title: "Discourse link across sentences",
        request: LookupRequest(
            selectedText: "That's where things get tricky.",
            surroundingContext: "The first two steps are straightforward. The team can collect the data and clean it quickly. That's where things get tricky.",
            documentKind: .text
        ),
        requiredSelectionPhrases: ["where", "tricky"]
    ),
    QualitySample(
        id: "phrasal-verb",
        title: "Phrasal verb as a reusable chunk",
        request: LookupRequest(
            selectedText: "She pulled it off.",
            surroundingContext: "Nobody thought the presentation would work with so little time to prepare, but she pulled it off.",
            documentKind: .text
        ),
        requiredSelectionPhrases: ["pulled", "off"]
    ),
    QualitySample(
        id: "complex-sentence",
        title: "Complex sentence structure",
        request: LookupRequest(
            selectedText: "Although the data looked promising at first, the pattern disappeared once the team controlled for age.",
            surroundingContext: "The report sounded convincing in the abstract. Although the data looked promising at first, the pattern disappeared once the team controlled for age.",
            documentKind: .text
        ),
        requiredSelectionPhrases: ["Although", "once", "controlled"]
    ),
    QualitySample(
        id: "learner-trap",
        title: "Common learner misunderstanding",
        request: LookupRequest(
            selectedText: "I'm good.",
            surroundingContext: "The waiter asked if she wanted another coffee, and she smiled and said, \"I'm good.\"",
            documentKind: .text
        ),
        requiredSelectionPhrases: ["good"]
    )
]

private extension ExplanationResult {
    var combinedSearchText: String {
        [
            chineseExplanation,
            grammarAnalysis,
            usageScenarios.joined(separator: " "),
            keyPhrases.joined(separator: " "),
            naturalExpressionNotes
        ].joined(separator: " ")
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func containsAny(of needles: [String]) -> Bool {
        needles.contains { localizedCaseInsensitiveContains($0) }
    }

    func containsIgnoringCaseAndPunctuation(_ other: String) -> Bool {
        normalizedForQualityCheck.contains(other.normalizedForQualityCheck)
    }

    var normalizedForQualityCheck: String {
        lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
