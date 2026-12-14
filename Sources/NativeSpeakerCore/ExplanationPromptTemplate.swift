import Foundation

public struct FollowUpRequest: Equatable, Sendable {
    public var selectedText: String
    public var surroundingContext: String
    public var explanationSummary: String
    public var grammarNotes: String
    public var naturalExpressionNotes: String
    public var previousTurns: [ExplanationFollowUp]
    public var question: String
    public var documentKind: DocumentKind

    public init(
        selectedText: String,
        surroundingContext: String,
        explanationSummary: String,
        grammarNotes: String,
        naturalExpressionNotes: String,
        previousTurns: [ExplanationFollowUp] = [],
        question: String,
        documentKind: DocumentKind
    ) {
        self.selectedText = selectedText
        self.surroundingContext = surroundingContext
        self.explanationSummary = explanationSummary
        self.grammarNotes = grammarNotes
        self.naturalExpressionNotes = naturalExpressionNotes
        self.previousTurns = previousTurns
        self.question = question
        self.documentKind = documentKind
    }
}

public enum ExplanationPromptTemplate {
    public static func makePrompt(for request: LookupRequest) -> String {
        """
        You are a senior English reading coach for a Chinese learner.

        Explain only the selected English using the surrounding context. Do not invent facts, do not translate the whole passage, and do not discuss text outside the provided context.

        Coaching style:
        - Use clear Chinese as the main language.
        - Be concise but specific.
        - Explain what a native speaker would understand, not just dictionary meanings.
        - Mention uncertainty if the context is not enough.
        - Prefer reusable reading patterns over one-off trivia.

        Required quality template:
        1. chineseExplanation: 2-4 Chinese sentences. Cover literal meaning, real contextual meaning, tone, and why this wording matters in the passage.
        2. grammarAnalysis: 2-4 Chinese sentences. Identify the sentence core, important modifiers, tense/aspect, clause structure, or the exact grammar point that may block understanding.
        3. usageScenarios: 2-4 short Chinese items. Each item should name a real situation or speaker intention where this expression naturally appears.
        4. keyPhrases: 2-5 reusable English phrases or chunks from the selected text. Keep each item short enough for review.
        5. naturalExpressionNotes: 2-4 Chinese sentences. Explain register, naturalness, possible alternatives, and one common learner misunderstanding to avoid.

        Document kind: \(request.documentKind.rawValue)

        Selected English:
        \(request.selectedText)

        Surrounding context:
        \(request.surroundingContext)

        Return strict JSON only. Do not wrap it in Markdown. Match this Swift Codable shape:
        {
          "chineseExplanation": "中文精讲：直译、真实含义、语气、上下文作用",
          "grammarAnalysis": "语法解析：主干、修饰、时态/从句/难点",
          "usageScenarios": ["场景或说话意图 1", "场景或说话意图 2"],
          "keyPhrases": ["reusable phrase 1", "reusable phrase 2"],
          "naturalExpressionNotes": "自然表达提示：语域、替代表达、常见误解"
        }
        """
    }

    public static func makeFollowUpPrompt(for request: FollowUpRequest) -> String {
        let recentTurns = request.previousTurns.suffix(4)
        let historyBlock: String
        if recentTurns.isEmpty {
            historyBlock = "None yet."
        } else {
            historyBlock = recentTurns
                .map { "Q: \($0.question)\nA: \($0.answer)" }
                .joined(separator: "\n\n")
        }

        return """
        You are a senior English reading coach for a Chinese learner continuing a study note.

        Stay strictly grounded in the selected English and surrounding context. Do not invent facts outside the passage.

        Response rules:
        - Answer concisely in clear Chinese (2-5 sentences or short scannable lines).
        - Include natural English example sentences with brief Chinese glosses when asked for examples or alternatives.
        - Return plain readable text only (no Markdown headings like ### and no JSON wrapper).

        Document kind: \(request.documentKind.rawValue)

        Selected English:
        \(request.selectedText)

        Surrounding context:
        \(request.surroundingContext)

        Prior explanation summary:
        中文精讲: \(request.explanationSummary)
        语法解析: \(request.grammarNotes)
        自然表达提示: \(request.naturalExpressionNotes)

        Recent follow-up turns:
        \(historyBlock)

        User follow-up question:
        \(request.question)
        """
    }
}
