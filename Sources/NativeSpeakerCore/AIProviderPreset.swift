import Foundation

public struct AIProviderPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let setupHint: String
    public let configuration: AIProviderConfiguration
    public let requiresManualConnectionDetails: Bool

    public init(
        id: String,
        title: String,
        subtitle: String,
        setupHint: String,
        configuration: AIProviderConfiguration,
        requiresManualConnectionDetails: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.setupHint = setupHint
        self.configuration = configuration
        self.requiresManualConnectionDetails = requiresManualConnectionDetails
    }

    public static let openAI = AIProviderPreset(
        id: "openai",
        title: "OpenAI",
        subtitle: "Official OpenAI endpoint with the app default model.",
        setupHint: "Best when you want the least setup. Paste an OpenAI API key and keep the default Responses path.",
        configuration: .defaultOpenAI
    )

    public static let custom = AIProviderPreset(
        id: "openai-compatible-custom",
        title: "Custom",
        subtitle: "For OpenAI-compatible proxies, gateways, or local services.",
        setupHint: "Use this when your provider gives you a custom Base URL and exact model name.",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "",
            model: ""
        ),
        requiresManualConnectionDetails: true
    )

    public static let deepSeek = AIProviderPreset(
        id: "deepseek",
        title: "DeepSeek",
        subtitle: "OpenAI-compatible chat endpoint for DeepSeek models.",
        setupHint: "A cost-conscious option for long-context reading help. Add a DeepSeek API key after applying the preset.",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.deepseek.com",
            model: "deepseek-v4-flash"
        )
    )

    public static let kimi = AIProviderPreset(
        id: "kimi-moonshot",
        title: "Kimi / Moonshot",
        subtitle: "OpenAI-compatible chat endpoint from Moonshot AI.",
        setupHint: "Good for bilingual Chinese-English reading workflows. Add a Moonshot API key after applying the preset.",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.moonshot.ai/v1",
            model: "kimi-k2.6"
        )
    )

    public static let minimax = AIProviderPreset(
        id: "minimax",
        title: "MiniMax",
        subtitle: "OpenAI-compatible chat endpoint for MiniMax M-series models.",
        setupHint: "Uses MiniMax's international endpoint. China accounts can switch Base URL to https://api.minimaxi.com/v1 in connection details.",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.minimax.io/v1",
            model: "MiniMax-M3"
        )
    )

    public static let glmZhipu = AIProviderPreset(
        id: "glm-zhipu",
        title: "GLM / Zhipu",
        subtitle: "OpenAI-compatible chat endpoint for GLM models.",
        setupHint: "Use this for Zhipu AI / GLM accounts. Add a Zhipu API key after applying the preset.",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://open.bigmodel.cn/api/paas/v4/",
            model: "glm-5.1"
        )
    )

    public static let all: [AIProviderPreset] = [
        .openAI,
        .custom,
        .deepSeek,
        .kimi,
        .minimax,
        .glmZhipu
    ]

    public static func preset(id: String) -> AIProviderPreset? {
        all.first { $0.id == id }
    }

    public static func matchingPreset(for configuration: AIProviderConfiguration) -> AIProviderPreset {
        let normalized = configuration.normalized

        if let exactProvider = allKnownProviders.first(where: { $0.matchesProviderBase(of: normalized) }) {
            return exactProvider
        }

        if normalized.providerKind == .openAI {
            return .openAI
        }

        return .custom
    }

    private static var allKnownProviders: [AIProviderPreset] {
        all.filter { $0.id != custom.id }
    }

    private func matchesProviderBase(of configuration: AIProviderConfiguration) -> Bool {
        let presetConfiguration = self.configuration.normalized
        guard configuration.providerKind == presetConfiguration.providerKind else {
            return false
        }

        return Self.normalizedBaseURL(configuration.baseURL) == Self.normalizedBaseURL(presetConfiguration.baseURL)
    }

    private static func normalizedBaseURL(_ baseURL: String) -> String {
        baseURL
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            .lowercased()
    }
}

public struct AIProviderPresetMemory: Codable, Equatable, Sendable {
    public var configurationsByPresetID: [String: AIProviderConfiguration]

    public init(configurationsByPresetID: [String: AIProviderConfiguration] = [:]) {
        self.configurationsByPresetID = configurationsByPresetID
    }

    public func configuration(for preset: AIProviderPreset) -> AIProviderConfiguration {
        configurationsByPresetID[preset.id]?.normalized ?? preset.configuration.normalized
    }

    public mutating func remember(_ configuration: AIProviderConfiguration, for presetID: String) {
        configurationsByPresetID[presetID] = configuration.normalized
    }
}

public struct AIProviderDisplayIdentity: Equatable, Sendable {
    public var providerName: String
    public var connectionProtocol: String
    public var presetID: String

    public init(providerName: String, connectionProtocol: String, presetID: String) {
        self.providerName = providerName
        self.connectionProtocol = connectionProtocol
        self.presetID = presetID
    }
}

public extension AIProviderConfiguration {
    var displayIdentity: AIProviderDisplayIdentity {
        let preset = AIProviderPreset.matchingPreset(for: self)
        return AIProviderDisplayIdentity(
            providerName: preset.title,
            connectionProtocol: normalized.providerKind.title,
            presetID: preset.id
        )
    }
}
