import Foundation

public enum HistoryFilterScope: String, CaseIterable, Identifiable, Sendable {
    case all
    case favorites

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .all: "All"
        case .favorites: "Favorites"
        }
    }
}

public enum HistoryQuery {
    public static func filter(
        _ items: [LookupHistoryItem],
        scope: HistoryFilterScope = .all,
        documentID: UUID? = nil,
        searchQuery: String = ""
    ) -> [LookupHistoryItem] {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)

        return items.filter { item in
            if scope == .favorites && !item.isFavorite {
                return false
            }
            if let documentID, item.documentID != documentID {
                return false
            }
            guard !trimmedQuery.isEmpty else {
                return true
            }
            return item.selectedText.localizedCaseInsensitiveContains(trimmedQuery)
                || item.explanationSummary.localizedCaseInsensitiveContains(trimmedQuery)
                || item.grammarNotes.localizedCaseInsensitiveContains(trimmedQuery)
                || item.usageScenarios.localizedCaseInsensitiveContains(trimmedQuery)
                || item.keyPhrases.localizedCaseInsensitiveContains(trimmedQuery)
                || item.naturalExpressionNotes.localizedCaseInsensitiveContains(trimmedQuery)
                || item.followUps.contains {
                    $0.question.localizedCaseInsensitiveContains(trimmedQuery)
                        || $0.answer.localizedCaseInsensitiveContains(trimmedQuery)
                }
        }
    }
}

public enum HistoryClipboardFormatter {
    public static func format(selectedText: String, result: ExplanationResult) -> String {
        formatSections(
            selectedText: selectedText,
            chineseExplanation: result.chineseExplanation,
            grammarAnalysis: result.grammarAnalysis,
            usageScenarioLines: result.usageScenarios,
            keyPhraseLines: result.keyPhrases,
            naturalExpressionNotes: result.naturalExpressionNotes
        )
    }

    public static func format(item: LookupHistoryItem) -> String {
        formatSections(
            selectedText: item.selectedText,
            chineseExplanation: item.explanationSummary,
            grammarAnalysis: item.grammarNotes,
            usageScenarioLines: item.usageScenarios.components(separatedBy: .newlines),
            keyPhraseLines: item.keyPhrases.components(separatedBy: .newlines),
            naturalExpressionNotes: item.naturalExpressionNotes,
            followUps: item.followUps
        )
    }

    private static func formatSections(
        selectedText: String,
        chineseExplanation: String,
        grammarAnalysis: String,
        usageScenarioLines: [String],
        keyPhraseLines: [String],
        naturalExpressionNotes: String,
        followUps: [ExplanationFollowUp] = []
    ) -> String {
        var sections: [String] = []

        let trimmedSelection = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedSelection.isEmpty {
            sections.append("> \(trimmedSelection)")
        }

        let trimmedExplanation = chineseExplanation.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedExplanation.isEmpty {
            sections.append("中文精讲\n\(trimmedExplanation)")
        }

        let trimmedGrammar = grammarAnalysis.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedGrammar.isEmpty {
            sections.append("语法解析\n\(trimmedGrammar)")
        }

        let formattedScenarios = bulletLines(from: usageScenarioLines)
        if !formattedScenarios.isEmpty {
            sections.append("场景与语气\n\(formattedScenarios)")
        }

        let formattedPhrases = bulletLines(from: keyPhraseLines)
        if !formattedPhrases.isEmpty {
            sections.append("可复用表达\n\(formattedPhrases)")
        }

        let trimmedNotes = naturalExpressionNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            sections.append("自然表达提示\n\(trimmedNotes)")
        }

        let formattedFollowUps = followUps
            .compactMap { turn -> String? in
                let q = turn.question.trimmingCharacters(in: .whitespacesAndNewlines)
                let a = turn.answer.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !q.isEmpty || !a.isEmpty else {
                    return nil
                }
                return "Q: \(q)\nA: \(a)"
            }
            .joined(separator: "\n\n")
        if !formattedFollowUps.isEmpty {
            sections.append("追问笔记\n\(formattedFollowUps)")
        }

        return sections.joined(separator: "\n\n")
    }

    private static func bulletLines(from rawLines: [String]) -> String {
        rawLines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { "- \($0)" }
            .joined(separator: "\n")
    }
}
