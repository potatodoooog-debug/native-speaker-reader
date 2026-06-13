import Foundation

public enum AIClientError: Error, LocalizedError {
    case missingAPIKey
    case invalidResponse
    case invalidConfiguration(String)
    case requestFailed(Int, String)
    case emptySelection

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "Please add a provider API key in Settings."
        case .invalidResponse:
            "The AI response could not be parsed."
        case .invalidConfiguration(let message):
            message
        case .requestFailed(let statusCode, let message):
            "AI provider request failed with status \(statusCode): \(message)"
        case .emptySelection:
            "Select a word, sentence, or paragraph before asking for an explanation."
        }
    }
}

public enum AIProviderKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case openAI
    case openAICompatible

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .openAI:
            "OpenAI"
        case .openAICompatible:
            "OpenAI-compatible"
        }
    }
}

public enum AIEndpointKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case responses
    case chatCompletions

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .responses:
            "Responses"
        case .chatCompletions:
            "Chat Completions"
        }
    }

    fileprivate var pathComponent: String {
        switch self {
        case .responses:
            "responses"
        case .chatCompletions:
            "chat/completions"
        }
    }
}

public struct AIProviderConfiguration: Codable, Equatable, Sendable {
    public var providerKind: AIProviderKind
    public var endpointKind: AIEndpointKind
    public var baseURL: String
    public var model: String

    public init(
        providerKind: AIProviderKind,
        endpointKind: AIEndpointKind,
        baseURL: String,
        model: String
    ) {
        self.providerKind = providerKind
        self.endpointKind = endpointKind
        self.baseURL = baseURL
        self.model = model
    }

    public static let defaultOpenAI = AIProviderConfiguration(
        providerKind: .openAI,
        endpointKind: .responses,
        baseURL: "https://api.openai.com/v1",
        model: "gpt-4.1-mini"
    )

    public var normalized: AIProviderConfiguration {
        var copy = self
        copy.baseURL = copy.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.model = copy.model.trimmingCharacters(in: .whitespacesAndNewlines)

        if copy.providerKind == .openAI, copy.baseURL.isEmpty {
            copy.baseURL = Self.defaultOpenAI.baseURL
        }
        if copy.providerKind == .openAI, copy.model.isEmpty {
            copy.model = Self.defaultOpenAI.model
        }

        return copy
    }

    public var displaySummary: String {
        let normalized = normalized
        return "\(normalized.providerKind.title) · \(normalized.endpointKind.title) · \(normalized.model)"
    }

    public var redactedEndpointSummary: String {
        let normalized = normalized
        guard let url = try? normalized.endpointURL() else {
            return "Endpoint not ready"
        }

        let scheme = url.scheme ?? "https"
        let host = url.host ?? "unknown"
        let port = url.port.map { ":\($0)" } ?? ""
        return "\(scheme)://\(host)\(port)"
    }

    public func endpointURL() throws -> URL {
        let normalized = normalized
        guard !normalized.baseURL.isEmpty else {
            throw AIClientError.invalidConfiguration("Add a Base URL for the selected AI provider.")
        }
        guard !normalized.model.isEmpty else {
            throw AIClientError.invalidConfiguration("Add a model name for the selected AI provider.")
        }

        let base = normalized.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let endpointPath = normalized.endpointKind.pathComponent
        let endpointString = base.hasSuffix(endpointPath) ? base : "\(base)/\(endpointPath)"

        guard let url = URL(string: endpointString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            throw AIClientError.invalidConfiguration("Base URL must be a valid http or https URL.")
        }

        return url
    }
}

public protocol AIClient: Sendable {
    func explain(_ request: LookupRequest, apiKey: String) async throws -> ExplanationResult
}

public struct OpenAIResponsesClient: AIClient {
    public var configuration: AIProviderConfiguration
    private var endpointOverride: URL?
    private let session: URLSession

    public var model: String {
        get { configuration.model }
        set { configuration.model = newValue }
    }

    public var endpoint: URL {
        endpointOverride ?? (try? configuration.endpointURL()) ?? URL(string: AIProviderConfiguration.defaultOpenAI.baseURL + "/responses")!
    }

    public init(
        model: String = "gpt-4.1-mini",
        endpoint: URL = URL(string: "https://api.openai.com/v1/responses")!,
        session: URLSession = .shared
    ) {
        self.configuration = AIProviderConfiguration(
            providerKind: .openAI,
            endpointKind: .responses,
            baseURL: "https://api.openai.com/v1",
            model: model
        )
        self.endpointOverride = endpoint
        self.session = session
    }

    public init(
        configuration: AIProviderConfiguration,
        session: URLSession = .shared
    ) {
        self.configuration = configuration.normalized
        self.endpointOverride = nil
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

        let configuration = configuration.normalized
        let endpointURL = try endpointOverride ?? configuration.endpointURL()
        var urlRequest = URLRequest(url: endpointURL)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let prompt = prompt(for: request)
        switch configuration.endpointKind {
        case .responses:
            urlRequest.httpBody = try JSONEncoder().encode(OpenAIResponsesRequest(
                model: configuration.model,
                input: prompt
            ))
        case .chatCompletions:
            urlRequest.httpBody = try JSONEncoder().encode(OpenAIChatCompletionsRequest(
                model: configuration.model,
                messages: [
                    OpenAIChatMessage(role: "user", content: prompt)
                ]
            ))
        }

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = Self.safeErrorMessage(from: data)
            throw AIClientError.requestFailed(httpResponse.statusCode, message)
        }

        switch configuration.endpointKind {
        case .responses:
            return try ExplanationResultParser.parseResponsesData(data)
        case .chatCompletions:
            return try parseChatCompletionsData(data)
        }
    }

    private static func safeErrorMessage(from data: Data) -> String {
        let fallback = String(data: data, encoding: .utf8) ?? "No response body"
        let message: String

        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = object["error"] as? [String: Any],
           let apiMessage = error["message"] as? String {
            message = apiMessage
        } else {
            message = fallback
        }

        return redactSecrets(in: message).prefix(500).description
    }

    private static func redactSecrets(in message: String) -> String {
        let pattern = #"sk-[A-Za-z0-9_\-\*]{4,}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return message
        }

        let range = NSRange(message.startIndex..<message.endIndex, in: message)
        return regex.stringByReplacingMatches(
            in: message,
            range: range,
            withTemplate: "[redacted API key]"
        )
    }

    private func parseChatCompletionsData(_ data: Data) throws -> ExplanationResult {
        let response = try JSONDecoder().decode(OpenAIChatCompletionsResponse.self, from: data)
        guard let content = response.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty else {
            throw AIClientError.invalidResponse
        }
        return try ExplanationResultParser.parseGeneratedText(content)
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

private struct OpenAIChatCompletionsRequest: Encodable {
    let model: String
    let messages: [OpenAIChatMessage]
}

private struct OpenAIChatMessage: Codable {
    let role: String
    let content: String?
}

private struct OpenAIChatCompletionsResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: OpenAIChatMessage
    }
}
