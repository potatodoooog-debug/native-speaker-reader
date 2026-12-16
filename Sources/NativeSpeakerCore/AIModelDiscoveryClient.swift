import Foundation

public struct AIModelDiscoveryCatalog: Equatable, Sendable {
    public var chatModels: [String]
    public var ttsModels: [String]

    public init(chatModels: [String], ttsModels: [String] = []) {
        self.chatModels = chatModels
        self.ttsModels = ttsModels
    }
}

public protocol AIModelDiscoveryClientProtocol: Sendable {
    func fetchModels(configuration: AIProviderConfiguration, apiKey: String) async throws -> [String]
    func fetchModelCatalog(configuration: AIProviderConfiguration, apiKey: String) async throws -> AIModelDiscoveryCatalog
}

public extension AIModelDiscoveryClientProtocol {
    func fetchModelCatalog(configuration: AIProviderConfiguration, apiKey: String) async throws -> AIModelDiscoveryCatalog {
        let models = try await fetchModels(configuration: configuration, apiKey: apiKey)
        return AIModelDiscoveryCatalog(chatModels: models, ttsModels: [])
    }
}

public struct AIModelDiscoveryClient: AIModelDiscoveryClientProtocol {
    private let session: URLSession
    private let timeoutInterval: TimeInterval

    private static let excludedSubstrings = [
        "embedding",
        "whisper",
        "tts",
        "dall-e",
        "moderation",
        "babbage-002",
        "davinci-002",
        "audio-preview",
        "realtime",
        "imagen",
        "veo",
        "aqa",
        "rerank",
        "bge-",
        "flux",
        "stable-diffusion",
        "sora",
        "transcribe",
        "speech",
        "live-",
        "-live"
    ]

    private static let ttsExcludedSubstrings = [
        "embedding",
        "whisper",
        "realtime",
        "live-",
        "-live"
    ]

    public init(session: URLSession = .shared, timeoutInterval: TimeInterval = 12) {
        self.session = session
        self.timeoutInterval = timeoutInterval
    }

    public static func modelsEndpointURL(for configuration: AIProviderConfiguration) throws -> URL {
        let normalized = configuration.normalized
        guard !normalized.baseURL.isEmpty else {
            throw AIClientError.invalidConfiguration("Add a Base URL for the selected AI provider.")
        }

        var base = normalized.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        for suffix in ["/chat/completions", "/responses", "/messages"] {
            if base.lowercased().hasSuffix(suffix) {
                base = String(base.dropLast(suffix.count))
                break
            }
        }
        base = base.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        guard let baseURL = URL(string: base),
              let baseScheme = baseURL.scheme?.lowercased(),
              ["http", "https"].contains(baseScheme),
              baseURL.host != nil else {
            throw AIClientError.invalidConfiguration("Base URL must be a valid http or https URL.")
        }

        let endpointString: String
        if base.lowercased().hasSuffix("/models") {
            endpointString = base
        } else if normalized.endpointKind == .anthropicMessages && (baseURL.path.isEmpty || baseURL.path == "/") {
            endpointString = "\(base)/v1/models"
        } else {
            endpointString = "\(base)/models"
        }

        guard let url = URL(string: endpointString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            throw AIClientError.invalidConfiguration("Base URL must be a valid http or https URL.")
        }

        return url
    }

    public func fetchModels(configuration: AIProviderConfiguration, apiKey: String) async throws -> [String] {
        try await fetchModelCatalog(configuration: configuration, apiKey: apiKey).chatModels
    }

    public func fetchModelCatalog(configuration: AIProviderConfiguration, apiKey: String) async throws -> AIModelDiscoveryCatalog {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AIClientError.missingAPIKey
        }

        let normalized = configuration.normalized
        let endpointURL = try Self.modelsEndpointURL(for: normalized)

        var urlRequest = URLRequest(url: endpointURL, timeoutInterval: timeoutInterval)
        urlRequest.httpMethod = "GET"
        if normalized.endpointKind == .anthropicMessages {
            urlRequest.setValue(trimmedKey, forHTTPHeaderField: "x-api-key")
            urlRequest.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        } else {
            urlRequest.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = Self.safeErrorMessage(from: data)
            throw AIClientError.requestFailed(httpResponse.statusCode, message)
        }

        return try Self.parseModelCatalog(
            from: data,
            endpointURL: endpointURL,
            recommendedOrder: AIProviderPreset.matchingPreset(for: normalized).recommendedModels.map(\.id)
        )
    }

    private static func parseModelCatalog(
        from data: Data,
        endpointURL: URL,
        recommendedOrder: [String]
    ) throws -> AIModelDiscoveryCatalog {
        guard let jsonObject = try? JSONSerialization.jsonObject(with: data) else {
            throw AIClientError.invalidResponse
        }

        var rawIDs: [String] = []
        if let dictionary = jsonObject as? [String: Any] {
            if let dataArray = dictionary["data"] as? [[String: Any]] {
                rawIDs.append(contentsOf: dataArray.compactMap { $0["id"] as? String ?? $0["name"] as? String })
            }
            if rawIDs.isEmpty, let modelsArray = dictionary["models"] as? [[String: Any]] {
                rawIDs.append(contentsOf: modelsArray.compactMap { $0["name"] as? String ?? $0["id"] as? String })
            }
        } else if let array = jsonObject as? [[String: Any]] {
            rawIDs.append(contentsOf: array.compactMap { $0["id"] as? String ?? $0["name"] as? String })
        } else {
            throw AIClientError.invalidResponse
        }

        let isGoogleHost = endpointURL.host?.lowercased().contains("googleapis.com") == true
        var deduplicated: [String] = []
        var seen: Set<String> = []
        for rawID in rawIDs {
            var cleaned = rawID.trimmingCharacters(in: .whitespacesAndNewlines)
            if isGoogleHost, cleaned.hasPrefix("models/") {
                cleaned = String(cleaned.dropFirst("models/".count))
            }
            guard !cleaned.isEmpty, seen.insert(cleaned).inserted else {
                continue
            }
            deduplicated.append(cleaned)
        }

        let ttsModelsRaw = deduplicated.filter { modelID in
            let lowered = modelID.lowercased()
            return lowered.contains("tts")
                && !ttsExcludedSubstrings.contains(where: { lowered.contains($0) })
        }
        let ttsPriorityOrder = SpeechModelOption.catalog(for: .gemini).map(\.id)
            + SpeechModelOption.catalog(for: .openAI).map(\.id)
        let prioritizedTTSModels = prioritize(ttsModelsRaw, recommendedOrder: ttsPriorityOrder)

        let filteredChat = deduplicated.filter { modelID in
            let lowered = modelID.lowercased()
            return !excludedSubstrings.contains(where: { lowered.contains($0) })
        }
        let chatPool = filteredChat.isEmpty && prioritizedTTSModels.isEmpty ? deduplicated : filteredChat
        let prioritizedChatModels = prioritize(chatPool, recommendedOrder: recommendedOrder)

        return AIModelDiscoveryCatalog(
            chatModels: prioritizedChatModels,
            ttsModels: prioritizedTTSModels
        )
    }

    private static func prioritize(_ models: [String], recommendedOrder: [String]) -> [String] {
        guard !recommendedOrder.isEmpty else {
            return models
        }
        let recommendedSet = Set(recommendedOrder)
        let prioritized = recommendedOrder.filter { models.contains($0) }
        let remaining = models.filter { !recommendedSet.contains($0) }
        return prioritized + remaining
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
        return AISecretRedactor.redact(message).prefix(400).description
    }
}
