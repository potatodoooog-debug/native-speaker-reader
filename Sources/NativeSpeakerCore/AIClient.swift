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
    case chatCompletions
    case responses
    case anthropicMessages

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .chatCompletions:
            "Chat Completions"
        case .responses:
            "OpenAI Responses"
        case .anthropicMessages:
            "Anthropic Messages"
        }
    }

    public var plainChineseDescription: String {
        switch self {
        case .chatCompletions:
            "通用标准协议（DeepSeek / Gemini / 绝大多数中转站）"
        case .responses:
            "OpenAI 官方新一代协议（仅 OpenAI 及支持代理）"
        case .anthropicMessages:
            "Claude 原生协议（仅 Anthropic 或 /v1/messages 中转）"
        }
    }

    fileprivate var pathComponent: String {
        switch self {
        case .chatCompletions:
            "chat/completions"
        case .responses:
            "responses"
        case .anthropicMessages:
            "messages"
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
        model: "gpt-6-luna"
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
        guard let baseURL = URL(string: base),
              let baseScheme = baseURL.scheme?.lowercased(),
              ["http", "https"].contains(baseScheme),
              baseURL.host != nil else {
            throw AIClientError.invalidConfiguration("Base URL must be a valid http or https URL.")
        }

        let endpointString: String
        switch normalized.endpointKind {
        case .anthropicMessages:
            if base.lowercased().hasSuffix("/messages") {
                endpointString = base
            } else if baseURL.path.isEmpty || baseURL.path == "/" {
                endpointString = "\(base)/v1/messages"
            } else {
                endpointString = "\(base)/messages"
            }
        case .responses, .chatCompletions:
            let endpointPath = normalized.endpointKind.pathComponent
            endpointString = base.hasSuffix(endpointPath) ? base : "\(base)/\(endpointPath)"
        }

        guard let url = URL(string: endpointString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            throw AIClientError.invalidConfiguration("Base URL must be a valid http or https URL.")
        }

        return url
    }
}

public struct AIConnectionPingResult: Equatable, Sendable {
    public var latencyMilliseconds: Int
    public var model: String

    public init(latencyMilliseconds: Int, model: String) {
        self.latencyMilliseconds = latencyMilliseconds
        self.model = model
    }
}

public enum AISecretRedactor {
    private static let rules: [(pattern: String, template: String)] = [
        (#"(?i)Bearer\s+[A-Za-z0-9\._\-\*]{6,}"#, "Bearer [redacted]"),
        (#"(?i)x-api-key\s*[:=]\s*[A-Za-z0-9\._\-\*]{6,}"#, "x-api-key: [redacted]"),
        (#"sk-[A-Za-z0-9_\-\*]{4,}"#, "[redacted API key]"),
        (#"AIza[A-Za-z0-9_\-]{6,}"#, "[redacted API key]"),
        (#"xai-[A-Za-z0-9_\-\*]{4,}"#, "[redacted API key]")
    ]

    public static func redact(_ message: String) -> String {
        var sanitized = message
        for rule in rules {
            guard let regex = try? NSRegularExpression(pattern: rule.pattern) else {
                continue
            }
            let range = NSRange(sanitized.startIndex..<sanitized.endIndex, in: sanitized)
            sanitized = regex.stringByReplacingMatches(
                in: sanitized,
                range: range,
                withTemplate: rule.template
            )
        }
        return sanitized
    }
}

public protocol AIClient: Sendable {
    func explain(_ request: LookupRequest, apiKey: String) async throws -> ExplanationResult
    func askFollowUp(_ request: FollowUpRequest, apiKey: String) async throws -> String
    func testConnection(apiKey: String) async throws -> AIConnectionPingResult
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
        model: String = "gpt-6-luna",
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
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AIClientError.missingAPIKey
        }

        let configuration = configuration.normalized
        let endpointURL = try endpointOverride ?? configuration.endpointURL()
        let prompt = ExplanationPromptTemplate.makePrompt(for: request)
        var urlRequest = makeURLRequest(
            endpointURL: endpointURL,
            apiKey: trimmedKey,
            endpointKind: configuration.endpointKind
        )
        urlRequest.httpBody = try encodeRequestBody(
            prompt: prompt,
            configuration: configuration,
            anthropicMaxTokens: 1536
        )

        let data = try await executeRequest(urlRequest)
        switch configuration.endpointKind {
        case .responses:
            return try ExplanationResultParser.parseResponsesData(data)
        case .chatCompletions:
            return try parseChatCompletionsData(data)
        case .anthropicMessages:
            let text = try parseAnthropicPlainText(data)
            return try ExplanationResultParser.parseGeneratedText(text)
        }
    }

    public func askFollowUp(_ request: FollowUpRequest, apiKey: String) async throws -> String {
        let question = request.question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else {
            throw AIClientError.emptySelection
        }
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AIClientError.missingAPIKey
        }

        let configuration = configuration.normalized
        let endpointURL = try endpointOverride ?? configuration.endpointURL()
        let prompt = ExplanationPromptTemplate.makeFollowUpPrompt(for: request)
        var urlRequest = makeURLRequest(
            endpointURL: endpointURL,
            apiKey: trimmedKey,
            endpointKind: configuration.endpointKind
        )
        urlRequest.httpBody = try encodeRequestBody(
            prompt: prompt,
            configuration: configuration,
            anthropicMaxTokens: 1536
        )

        let data = try await executeRequest(urlRequest)
        switch configuration.endpointKind {
        case .responses:
            return try ExplanationResultParser.parsePlainTextFromResponsesData(data)
        case .chatCompletions:
            return try parseChatCompletionsPlainText(data)
        case .anthropicMessages:
            return try parseAnthropicPlainText(data)
        }
    }

    public func testConnection(apiKey: String) async throws -> AIConnectionPingResult {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AIClientError.missingAPIKey
        }

        let configuration = configuration.normalized
        let endpointURL = try endpointOverride ?? configuration.endpointURL()
        var urlRequest = makeURLRequest(
            endpointURL: endpointURL,
            apiKey: trimmedKey,
            endpointKind: configuration.endpointKind,
            timeoutInterval: 15
        )
        urlRequest.httpBody = try encodeRequestBody(
            prompt: "Reply with OK.",
            configuration: configuration,
            anthropicMaxTokens: 128
        )

        let startedAt = CFAbsoluteTimeGetCurrent()
        let data = try await executeRequest(urlRequest)
        let elapsedMilliseconds = max(1, Int(((CFAbsoluteTimeGetCurrent() - startedAt) * 1000).rounded()))

        switch configuration.endpointKind {
        case .responses:
            _ = try ExplanationResultParser.parsePlainTextFromResponsesData(data)
        case .chatCompletions:
            let response = try JSONDecoder().decode(OpenAIChatCompletionsResponse.self, from: data)
            let message = response.choices.first?.message
            let hasContent = !(message?.content?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            let hasReasoning = !(message?.reasoningContent?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            guard hasContent || hasReasoning else {
                throw AIClientError.invalidResponse
            }
        case .anthropicMessages:
            _ = try parseAnthropicPlainText(data)
        }

        return AIConnectionPingResult(
            latencyMilliseconds: elapsedMilliseconds,
            model: configuration.model
        )
    }

    private func makeURLRequest(
        endpointURL: URL,
        apiKey: String,
        endpointKind: AIEndpointKind,
        timeoutInterval: TimeInterval? = nil
    ) -> URLRequest {
        var urlRequest = URLRequest(url: endpointURL)
        urlRequest.httpMethod = "POST"
        if let timeoutInterval {
            urlRequest.timeoutInterval = timeoutInterval
        }
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if endpointKind == .anthropicMessages {
            urlRequest.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            urlRequest.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        } else {
            urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        return urlRequest
    }

    private func encodeRequestBody(
        prompt: String,
        configuration: AIProviderConfiguration,
        anthropicMaxTokens: Int
    ) throws -> Data {
        switch configuration.endpointKind {
        case .responses:
            return try JSONEncoder().encode(OpenAIResponsesRequest(
                model: configuration.model,
                input: prompt
            ))
        case .chatCompletions:
            return try JSONEncoder().encode(OpenAIChatCompletionsRequest(
                model: configuration.model,
                messages: [
                    OpenAIChatMessage(role: "user", content: prompt)
                ]
            ))
        case .anthropicMessages:
            return try JSONEncoder().encode(AnthropicMessagesRequest(
                model: configuration.model,
                max_tokens: anthropicMaxTokens,
                messages: [
                    OpenAIChatMessage(role: "user", content: prompt)
                ]
            ))
        }
    }

    private func executeRequest(_ urlRequest: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = Self.safeErrorMessage(from: data)
            throw AIClientError.requestFailed(httpResponse.statusCode, message)
        }

        return data
    }

    private static func safeErrorMessage(from data: Data) -> String {
        let fallback = String(data: data, encoding: .utf8) ?? "No response body"
        let message: String

        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let error = object["error"] as? [String: Any],
               let apiMessage = error["message"] as? String {
                message = apiMessage
            } else if let topMessage = object["message"] as? String {
                message = topMessage
            } else {
                message = fallback
            }
        } else {
            message = fallback
        }

        return AISecretRedactor.redact(message).prefix(500).description
    }

    private func parseChatCompletionsData(_ data: Data) throws -> ExplanationResult {
        let content = try parseChatCompletionsPlainText(data)
        return try ExplanationResultParser.parseGeneratedText(content)
    }

    private func parseChatCompletionsPlainText(_ data: Data) throws -> String {
        let response = try JSONDecoder().decode(OpenAIChatCompletionsResponse.self, from: data)
        guard let rawContent = response.choices.first?.message.content else {
            throw AIClientError.invalidResponse
        }
        let cleaned = ExplanationResultParser.stripLeadingThinkingBlocks(rawContent)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw AIClientError.invalidResponse
        }
        return cleaned
    }

    private func parseAnthropicPlainText(_ data: Data) throws -> String {
        let response: AnthropicMessagesResponse
        do {
            response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)
        } catch {
            throw AIClientError.invalidResponse
        }

        let joined = response.content
            .compactMap(\.text)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
        let cleaned = ExplanationResultParser.stripLeadingThinkingBlocks(joined)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw AIClientError.invalidResponse
        }
        return cleaned
    }
}

public struct PreviewAIClient: AIClient {
    public init() {}

    public func explain(_ request: LookupRequest, apiKey: String) async throws -> ExplanationResult {
        let selectedText = request.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let reviewChunks = selectedText
            .split(separator: " ")
            .prefix(5)
            .map(String.init)

        return ExplanationResult(
            chineseExplanation: "“\(selectedText)” 的重点不是逐词翻译，而是看它在上下文里承担什么作用。真实阅读时要同时判断字面意思、说话人的态度，以及这句话为什么在这里出现。上下文不足时，应该保留一点判断余地，而不是硬编背景。",
            grammarAnalysis: "先找句子主干，再看哪些短语在补充范围、原因、对象或语气。遇到长句时，把修饰成分暂时拿开，先确认谁在做什么、重点落在哪里。这个拆法能避免只认识单词却误解整句。",
            usageScenarios: [
                "阅读长段落时，用来判断作者真正强调的重点。",
                "对话或叙事里，用来捕捉说话人的态度、轻重和潜台词。",
                "复习时，可把它当作一个可迁移的表达块，而不是孤立单词。"
            ],
            keyPhrases: reviewChunks.isEmpty ? [selectedText] : reviewChunks,
            naturalExpressionNotes: "自然表达的关键是判断它在当前场景里是否正式、委婉、口语或带强调。学习时不要只背中文释义，还要记住它适合回应什么情境。常见误区是把每个词都翻出来，却忽略整句话的功能。"
        )
    }

    public func askFollowUp(_ request: FollowUpRequest, apiKey: String) async throws -> String {
        let selectedText = request.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let question = request.question.trimmingCharacters(in: .whitespacesAndNewlines)
        return """
        针对“\(selectedText)”和你的追问“\(question)”：在真实交流里，这句话的核心是把态度自然地传给对方，不必按字面硬译。
        • 例句 1：That sounds like a lot to take in on your first day.（听起来你第一天需要消化的信息量真不小。）
        • 例句 2：Give me a minute—I’m still processing all of this.（给我一分钟，我还在消化这些内容。）
        """
    }

    public func testConnection(apiKey: String) async throws -> AIConnectionPingResult {
        AIConnectionPingResult(latencyMilliseconds: 1, model: "preview")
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

private struct AnthropicMessagesRequest: Encodable {
    let model: String
    let max_tokens: Int
    let messages: [OpenAIChatMessage]
}

private struct AnthropicMessagesResponse: Decodable {
    struct ContentBlock: Decodable {
        let type: String?
        let text: String?
    }

    let content: [ContentBlock]
}

private struct OpenAIChatMessage: Codable {
    let role: String
    let content: String?
    let reasoningContent: String?

    init(role: String, content: String?, reasoningContent: String? = nil) {
        self.role = role
        self.content = content
        self.reasoningContent = reasoningContent
    }

    enum CodingKeys: String, CodingKey {
        case role
        case content
        case reasoningContent = "reasoning_content"
    }
}

private struct OpenAIChatCompletionsResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: OpenAIChatMessage
    }
}
