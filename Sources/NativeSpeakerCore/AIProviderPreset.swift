import Foundation

public enum AIProviderCategory: String, CaseIterable, Sendable {
    case direct = "Providers"
    case routers = "Routers"
    case custom = "Custom"
}

public struct AIProviderRegionEndpoint: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let baseURL: String
    public let consoleURLString: String?

    public init(id: String, title: String, baseURL: String, consoleURLString: String? = nil) {
        self.id = id
        self.title = title
        self.baseURL = baseURL
        self.consoleURLString = consoleURLString
    }
}

public struct AIRecommendedModel: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String?

    public init(_ id: String, label: String? = nil) {
        self.id = id
        self.label = label
    }
}

public struct AIProviderPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let setupHint: String
    public let category: AIProviderCategory
    public let iconSystemName: String
    public let configuration: AIProviderConfiguration
    public let regions: [AIProviderRegionEndpoint]
    public let recommendedModels: [AIRecommendedModel]
    public let defaultConsoleURLString: String?
    public let additionalMatchingBaseURLs: [String]
    public let requiresManualConnectionDetails: Bool

    public init(
        id: String,
        title: String,
        subtitle: String,
        setupHint: String,
        category: AIProviderCategory = .direct,
        iconSystemName: String = "server.rack",
        configuration: AIProviderConfiguration,
        regions: [AIProviderRegionEndpoint] = [],
        recommendedModels: [AIRecommendedModel] = [],
        defaultConsoleURLString: String? = nil,
        additionalMatchingBaseURLs: [String] = [],
        requiresManualConnectionDetails: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.setupHint = setupHint
        self.category = category
        self.iconSystemName = iconSystemName
        self.configuration = configuration
        self.regions = regions
        self.recommendedModels = recommendedModels
        self.defaultConsoleURLString = defaultConsoleURLString
        self.additionalMatchingBaseURLs = additionalMatchingBaseURLs
        self.requiresManualConnectionDetails = requiresManualConnectionDetails
    }

    public static let openAI = AIProviderPreset(
        id: "openai",
        title: "OpenAI",
        subtitle: "Official OpenAI endpoint with Responses and GPT models.",
        setupHint: "Best when you want the least setup. Paste an OpenAI API key and keep the default Responses path.",
        category: .direct,
        iconSystemName: "sparkles",
        configuration: .defaultOpenAI,
        recommendedModels: [
            .init("gpt-4.1-mini", label: "Default"),
            .init("gpt-6-luna", label: "Fast"),
            .init("gpt-6.2-sol", label: "Quality")
        ],
        defaultConsoleURLString: "https://platform.openai.com/api-keys"
    )

    public static let deepSeek = AIProviderPreset(
        id: "deepseek",
        title: "DeepSeek",
        subtitle: "OpenAI-compatible chat endpoint for DeepSeek models.",
        setupHint: "A cost-conscious option for long-context reading help. Add a DeepSeek API key after applying the preset.",
        category: .direct,
        iconSystemName: "bolt.horizontal.circle",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.deepseek.com",
            model: "deepseek-flash"
        ),
        recommendedModels: [
            .init("deepseek-flash", label: "Fast"),
            .init("deepseek-v4-pro", label: "Pro"),
            .init("deepseek-chat", label: "Compat")
        ],
        defaultConsoleURLString: "https://platform.deepseek.com/api_keys",
        additionalMatchingBaseURLs: ["https://api.deepseek.com/v1"]
    )

    public static let gemini = AIProviderPreset(
        id: "gemini",
        title: "Gemini",
        subtitle: "Google AI Studio OpenAI-compatible chat endpoint.",
        setupHint: "Paste a Google AI Studio API key to use Gemini models for reading explanations and TTS.",
        category: .direct,
        iconSystemName: "wand.and.stars",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://generativelanguage.googleapis.com/v1beta/openai",
            model: "gemini-2.5-flash"
        ),
        recommendedModels: [
            .init("gemini-2.5-flash", label: "Fast"),
            .init("gemini-3.8-flash", label: "New"),
            .init("gemini-2.5-pro", label: "Pro")
        ],
        defaultConsoleURLString: "https://aistudio.google.com/apikey"
    )

    public static let anthropic = AIProviderPreset(
        id: "anthropic",
        title: "Anthropic",
        subtitle: "Native Anthropic Messages API for Claude models.",
        setupHint: "Uses Anthropic's /v1/messages protocol with x-api-key authentication.",
        category: .direct,
        iconSystemName: "text.quote",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .anthropicMessages,
            baseURL: "https://api.anthropic.com/v1",
            model: "claude-haiku-5-5"
        ),
        recommendedModels: [
            .init("claude-haiku-5-5", label: "Fast"),
            .init("claude-sonnet-5-5", label: "Balanced"),
            .init("claude-sonnet-4-5", label: "Compat")
        ],
        defaultConsoleURLString: "https://console.anthropic.com/settings/keys",
        additionalMatchingBaseURLs: ["https://api.anthropic.com"]
    )

    public static let kimi = AIProviderPreset(
        id: "kimi-moonshot",
        title: "Kimi / Moonshot",
        subtitle: "OpenAI-compatible chat endpoint from Moonshot AI.",
        setupHint: "Good for bilingual Chinese-English reading workflows. Choose China or Global to match your API key.",
        category: .direct,
        iconSystemName: "moon.stars",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.moonshot.cn/v1",
            model: "kimi-k3.1-pro-highspeed"
        ),
        regions: [
            .init(
                id: "cn",
                title: "China",
                baseURL: "https://api.moonshot.cn/v1",
                consoleURLString: "https://platform.moonshot.cn/console/api-keys"
            ),
            .init(
                id: "global",
                title: "Global",
                baseURL: "https://api.moonshot.ai/v1",
                consoleURLString: "https://platform.moonshot.ai/console/api-keys"
            )
        ],
        recommendedModels: [
            .init("kimi-k3.1-pro-highspeed", label: "Fast"),
            .init("kimi-k3.1-pro", label: "Pro"),
            .init("kimi-k2.6", label: "Compat")
        ]
    )

    public static let qwen = AIProviderPreset(
        id: "qwen-dashscope",
        title: "Qwen / Bailian",
        subtitle: "Alibaba Cloud Bailian / Model Studio compatible endpoint.",
        setupHint: "Choose China for Bailian (aliyuncs.com) or Global for Model Studio international accounts.",
        category: .direct,
        iconSystemName: "cloud",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1",
            model: "qwen-plus"
        ),
        regions: [
            .init(
                id: "cn",
                title: "China",
                baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1",
                consoleURLString: "https://bailian.console.aliyun.com/?apiKey=1"
            ),
            .init(
                id: "global",
                title: "Global",
                baseURL: "https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
                consoleURLString: "https://modelstudio.console.alibabacloud.com/"
            )
        ],
        recommendedModels: [
            .init("qwen-plus", label: "Balanced"),
            .init("qwen-turbo", label: "Fast"),
            .init("qwen-max", label: "Max")
        ]
    )

    public static let glmZhipu = AIProviderPreset(
        id: "glm-zhipu",
        title: "GLM / Zhipu",
        subtitle: "OpenAI-compatible chat endpoint for Zhipu / Z.ai GLM models.",
        setupHint: "Choose China (bigmodel.cn) or Global (z.ai) to match where your API key was created.",
        category: .direct,
        iconSystemName: "cpu",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://open.bigmodel.cn/api/paas/v4",
            model: "glm-5.3-flash"
        ),
        regions: [
            .init(
                id: "cn",
                title: "China",
                baseURL: "https://open.bigmodel.cn/api/paas/v4",
                consoleURLString: "https://open.bigmodel.cn/usercenter/apikeys"
            ),
            .init(
                id: "global",
                title: "Global",
                baseURL: "https://api.z.ai/api/paas/v4",
                consoleURLString: "https://z.ai/manage-apikey/apikey-list"
            )
        ],
        recommendedModels: [
            .init("glm-5.3-flash", label: "Fast"),
            .init("glm-5.3", label: "Pro"),
            .init("glm-5.1", label: "Compat")
        ]
    )

    public static let minimax = AIProviderPreset(
        id: "minimax",
        title: "MiniMax",
        subtitle: "OpenAI-compatible chat endpoint for MiniMax M-series models.",
        setupHint: "Choose China (minimaxi.com) or Global (minimax.io) to match your MiniMax account.",
        category: .direct,
        iconSystemName: "waveform",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.minimaxi.com/v1",
            model: "MiniMax-M4-Highspeed"
        ),
        regions: [
            .init(
                id: "cn",
                title: "China",
                baseURL: "https://api.minimaxi.com/v1",
                consoleURLString: "https://platform.minimaxi.com/user-center/basic-information/interface-key"
            ),
            .init(
                id: "global",
                title: "Global",
                baseURL: "https://api.minimax.io/v1",
                consoleURLString: "https://platform.minimax.io/user-center/basic-information/interface-key"
            )
        ],
        recommendedModels: [
            .init("MiniMax-M4-Highspeed", label: "Fast"),
            .init("MiniMax-M4", label: "Pro"),
            .init("MiniMax-M3", label: "Compat")
        ]
    )

    public static let openRouter = AIProviderPreset(
        id: "openrouter",
        title: "OpenRouter",
        subtitle: "Unified multi-model router across frontier & open models.",
        setupHint: "Use one OpenRouter key to switch between DeepSeek, Gemini, Claude, and more.",
        category: .routers,
        iconSystemName: "arrow.triangle.branch",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://openrouter.ai/api/v1",
            model: "deepseek/deepseek-chat"
        ),
        recommendedModels: [
            .init("deepseek/deepseek-chat", label: "Value"),
            .init("google/gemini-2.5-flash", label: "Fast"),
            .init("anthropic/claude-sonnet-4.5", label: "Quality")
        ],
        defaultConsoleURLString: "https://openrouter.ai/settings/keys"
    )

    public static let siliconFlow = AIProviderPreset(
        id: "siliconflow",
        title: "SiliconFlow",
        subtitle: "Fast hosted open-weight models with China and Global endpoints.",
        setupHint: "Choose China (.cn) or Global (.com) to match your SiliconFlow API key.",
        category: .routers,
        iconSystemName: "point.3.connected.trianglepath.dotted",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.siliconflow.cn/v1",
            model: "deepseek-ai/DeepSeek-V3"
        ),
        regions: [
            .init(
                id: "cn",
                title: "China",
                baseURL: "https://api.siliconflow.cn/v1",
                consoleURLString: "https://cloud.siliconflow.cn/account/ak"
            ),
            .init(
                id: "global",
                title: "Global",
                baseURL: "https://api.siliconflow.com/v1",
                consoleURLString: "https://cloud.siliconflow.com/account/ak"
            )
        ],
        recommendedModels: [
            .init("deepseek-ai/DeepSeek-V3", label: "Popular"),
            .init("Qwen/Qwen3-32B", label: "Fast")
        ]
    )

    public static let custom = AIProviderPreset(
        id: "openai-compatible-custom",
        title: "Custom",
        subtitle: "For proxies, gateways, or local OpenAI/Anthropic services.",
        setupHint: "Use this when your provider gives you a custom Base URL and exact model name.",
        category: .custom,
        iconSystemName: "slider.horizontal.3",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "",
            model: ""
        ),
        requiresManualConnectionDetails: true
    )

    public static let all: [AIProviderPreset] = [
        .openAI,
        .deepSeek,
        .gemini,
        .anthropic,
        .kimi,
        .qwen,
        .glmZhipu,
        .minimax,
        .openRouter,
        .siliconFlow,
        .custom
    ]

    public static func preset(id: String) -> AIProviderPreset? {
        all.first { $0.id == id }
    }

    public static func presets(in category: AIProviderCategory) -> [AIProviderPreset] {
        all.filter { $0.category == category }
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

    public static func healLegacyConfiguration(_ configuration: AIProviderConfiguration) -> AIProviderConfiguration {
        var copy = configuration.normalized
        if matchingPreset(for: copy).id == deepSeek.id,
           copy.model.trimmingCharacters(in: .whitespacesAndNewlines) == "deepseek-v4-flash" {
            copy.model = "deepseek-flash"
        }
        return copy
    }

    public func activeRegion(for baseURL: String) -> AIProviderRegionEndpoint? {
        let target = Self.normalizedBaseURL(baseURL)
        guard !target.isEmpty else {
            return nil
        }
        return regions.first { Self.normalizedBaseURL($0.baseURL) == target }
    }

    public func consoleURL(for baseURL: String) -> URL? {
        if let regionURL = activeRegion(for: baseURL)?.consoleURLString,
           let url = URL(string: regionURL) {
            return url
        }
        if let defaultConsoleURLString {
            return URL(string: defaultConsoleURLString)
        }
        return nil
    }

    public func isModified(from draft: AIProviderConfiguration) -> Bool {
        guard !requiresManualConnectionDetails else {
            return false
        }
        let normalizedDraft = draft.normalized
        let factory = configuration.normalized
        if normalizedDraft.providerKind != factory.providerKind {
            return true
        }
        if normalizedDraft.endpointKind != factory.endpointKind {
            return true
        }
        if !allOfficialNormalizedBaseURLs.contains(Self.normalizedBaseURL(normalizedDraft.baseURL)) {
            return true
        }
        if normalizedDraft.model != factory.model {
            return true
        }
        return false
    }

    private static var allKnownProviders: [AIProviderPreset] {
        all.filter { $0.id != custom.id }
    }

    private var allOfficialNormalizedBaseURLs: Set<String> {
        let raw = [configuration.baseURL] + regions.map(\.baseURL) + additionalMatchingBaseURLs
        return Set(raw.map(Self.normalizedBaseURL).filter { !$0.isEmpty })
    }

    private func matchesProviderBase(of configuration: AIProviderConfiguration) -> Bool {
        let presetConfiguration = self.configuration.normalized
        guard configuration.providerKind == presetConfiguration.providerKind else {
            return false
        }

        let candidate = Self.normalizedBaseURL(configuration.baseURL)
        return allOfficialNormalizedBaseURLs.contains(candidate)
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

    public mutating func reset(for presetID: String) {
        configurationsByPresetID.removeValue(forKey: presetID)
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
