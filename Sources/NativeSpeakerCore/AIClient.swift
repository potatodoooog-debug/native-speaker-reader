import Foundation

public enum AIClientError: Error, LocalizedError {
    case missingAPIKey
    case invalidResponse
    case requestFailed(Int, String)
    case emptySelection

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "Please add an OpenAI API key in Settings."
        case .invalidResponse:
            "The AI response could not be parsed."
        case .requestFailed(let statusCode, let message):
            "OpenAI request failed with status \(statusCode): \(message)"
        case .emptySelection:
            "Select a word, sentence, or paragraph before asking for an explanation."
        }
    }
}

public protocol AIClient: Sendable {
    func explain(_ request: LookupRequest, apiKey: String) async throws -> ExplanationResult
}

public struct OpenAIResponsesClient: AIClient {
    public var model: String
    public var endpoint: URL
    private let session: URLSession

    public init(
        model: String = "gpt-4.1-mini",
        endpoint: URL = URL(string: "https://api.openai.com/v1/responses")!,
        session: URLSession = .shared
    ) {
        self.model = model
        self.endpoint = endpoint
        self.session = session
    }

    public func explain(_ request: LookupRequest, apiKey: String) async throws -> ExplanationResult {
        let selectedText = request.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !selectedText.isEmpty else {
            throw AIClientError.emptySelection
        }
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIClientError.missingAPIKey
        }

        var urlRequest = URLRequest(url: endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(OpenAIResponsesRequest(
            model: model,
            input: prompt(for: request)
        ))

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "No response body"
            throw AIClientError.requestFailed(httpResponse.statusCode, message)
        }

        let decoded = try JSONDecoder().decode(OpenAIResponsesResponse.self, from: data)
        guard let text = decoded.outputText.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty else {
            throw AIClientError.invalidResponse
        }

        if let jsonData = text.data(using: .utf8),
           let parsed = try? JSONDecoder().decode(ExplanationResult.self, from: jsonData) {
            return parsed
        }

        return ExplanationResult(
            chineseExplanation: text,
            grammarAnalysis: "AI returned prose instead of structured JSON.",
            usageScenarios: [],
            keyPhrases: [],
            naturalExpressionNotes: ""
        )
    }

    private func prompt(for request: LookupRequest) -> String {
        """
        You are an English reading tutor for a Chinese learner.

        Explain only the selected English using the surrounding context. Do not infer from unavailable document text.

        Document kind: \(request.documentKind.rawValue)

        Selected English:
        \(request.selectedText)

        Surrounding context:
        \(request.surroundingContext)

        Return strict JSON only, matching this Swift Codable shape:
        {
          "chineseExplanation": "中文精讲，说明上下文里的准确含义、语气、潜台词或文体效果",
          "grammarAnalysis": "语法结构解析，指出主干、修饰、时态、从句或难点",
          "usageScenarios": ["常见使用场景 1", "常见使用场景 2"],
          "keyPhrases": ["重点词组或表达 1", "重点词组或表达 2"],
          "naturalExpressionNotes": "native speaker 自然表达提示，说明是否正式、口语、讽刺、委婉等"
        }
        """
    }
}

public struct PreviewAIClient: AIClient {
    public init() {}

    public func explain(_ request: LookupRequest, apiKey: String) async throws -> ExplanationResult {
        ExplanationResult(
            chineseExplanation: "“\(request.selectedText)” 在当前上下文中需要结合前后文理解。这里会给出中文释义、语气和潜台词。",
            grammarAnalysis: "这里会拆解句子主干、从句、修饰关系、时态和容易误读的结构。",
            usageScenarios: [
                "社交聊天中用于表达真实语气或隐含态度。",
                "长文阅读中用于判断作者立场或叙事节奏。"
            ],
            keyPhrases: request.selectedText
                .split(separator: " ")
                .prefix(4)
                .map(String.init),
            naturalExpressionNotes: "这里会说明 native speaker 是否常用、正式程度、口语色彩和可替代表达。"
        )
    }
}

private struct OpenAIResponsesRequest: Encodable {
    let model: String
    let input: String
}

private struct OpenAIResponsesResponse: Decodable {
    let output: [OutputItem]?

    var outputText: String {
        output?
            .flatMap { $0.content ?? [] }
            .compactMap(\.text)
            .joined(separator: "\n") ?? ""
    }

    struct OutputItem: Decodable {
        let content: [ContentItem]?
    }

    struct ContentItem: Decodable {
        let text: String?
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
