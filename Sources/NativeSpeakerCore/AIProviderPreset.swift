import Foundation

public enum AIProviderCategory: String, CaseIterable, Sendable {
    case official = "Official"
    case proxyAndCustom = "Proxy & Custom"

    public var chineseHint: String {
        switch self {
        case .official:
            "官方直连 · 用各平台官网 Key"
        case .proxyAndCustom:
            "多模型聚合平台或自定义中转"
        }
    }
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
    public let deprecatedModelAliases: [String: String]
    public let requiresManualConnectionDetails: Bool

    public var allowsProtocolSelection: Bool {
        requiresManualConnectionDetails
    }

    public init(
        id: String,
        title: String,
        subtitle: String,
        setupHint: String,
        category: AIProviderCategory = .official,
        iconSystemName: String = "server.rack",
        configuration: AIProviderConfiguration,
        regions: [AIProviderRegionEndpoint] = [],
        recommendedModels: [AIRecommendedModel] = [],
        defaultConsoleURLString: String? = nil,
        additionalMatchingBaseURLs: [String] = [],
        deprecatedModelAliases: [String: String] = [:],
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
        self.deprecatedModelAliases = deprecatedModelAliases
        self.requiresManualConnectionDetails = requiresManualConnectionDetails
    }

    public static let openAI = AIProviderPreset(
        id: "openai",
        title: "OpenAI",
        subtitle: "OpenAI 官方直连 · Key 可与 Voice 共用",
        setupHint: "Best when you want the least setup. Paste an OpenAI API key and keep the default Responses path.",
        category: .official,
        iconSystemName: "sparkles",
        configuration: .defaultOpenAI,
        recommendedModels: [
            .init("gpt-6-luna", label: "Fast"),
            .init("gpt-6.2-sol", label: "Balanced"),
            .init("gpt-6.3-astra", label: "Flagship")
        ],
        defaultConsoleURLString: "https://platform.openai.com/api-keys",
        deprecatedModelAliases: ["gpt-4.1-mini": "gpt-6-luna"]
    )

    public static let deepSeek = AIProviderPreset(
        id: "deepseek",
        title: "DeepSeek",
        subtitle: "DeepSeek 官方直连 · 高性价比精讲主力",
        setupHint: "A cost-conscious option for long-context reading help. Add a DeepSeek API key after applying the preset.",
        category: .official,
        iconSystemName: "bolt.horizontal.circle",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.deepseek.com",
            model: "deepseek-flash"
        ),
        recommendedModels: [
            .init("deepseek-flash", label: "Fast · V4.1"),
            .init("deepseek-v4-pro", label: "Pro")
        ],
        defaultConsoleURLString: "https://platform.deepseek.com/api_keys",
        additionalMatchingBaseURLs: ["https://api.deepseek.com/v1"],
        deprecatedModelAliases: [
            "deepseek-v4-flash": "deepseek-flash",
            "deepseek-chat": "deepseek-flash"
        ]
    )

    public static let gemini = AIProviderPreset(
        id: "gemini",
        title: "Gemini",
        subtitle: "Google AI Studio 直连 · Key 可与 Voice 共用",
        setupHint: "Paste a Google AI Studio API key to use Gemini models for reading explanations and TTS.",
        category: .official,
        iconSystemName: "wand.and.stars",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://generativelanguage.googleapis.com/v1beta/openai",
            model: "gemini-3.8-flash"
        ),
        recommendedModels: [
            .init("gemini-3.8-flash", label: "Fast"),
            .init("gemini-4-hydrogen", label: "G4 Fast"),
            .init("gemini-4-neon", label: "G4 Balanced"),
            .init("gemini-4-carbon", label: "G4 Pro")
        ],
        defaultConsoleURLString: "https://aistudio.google.com/apikey",
        deprecatedModelAliases: ["gemini-2.5-flash": "gemini-3.8-flash"]
    )

    public static let anthropic = AIProviderPreset(
        id: "anthropic",
        title: "Anthropic",
        subtitle: "Anthropic 官方原生接口 · Claude 系列",
        setupHint: "Uses Anthropic's /v1/messages protocol with x-api-key authentication.",
        category: .official,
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
            .init("claude-opus-5-5", label: "Flagship")
        ],
        defaultConsoleURLString: "https://console.anthropic.com/settings/keys",
        additionalMatchingBaseURLs: ["https://api.anthropic.com"]
    )

    public static let kimi = AIProviderPreset(
        id: "kimi-moonshot",
        title: "Kimi / Moonshot",
        subtitle: "Kimi 官方直连 · 支持国内/海外节点切换",
        setupHint: "Good for bilingual Chinese-English reading workflows. Choose China or Global to match your API key.",
        category: .official,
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
            .init("kimi-k3", label: "Standard")
        ]
    )

    public static let qwen = AIProviderPreset(
        id: "qwen-dashscope",
        title: "Qwen / Bailian",
        subtitle: "阿里云百炼官方直连 · 支持国内/海外节点",
        setupHint: "Choose China for Bailian (aliyuncs.com) or Global for Model Studio international accounts.",
        category: .official,
        iconSystemName: "cloud",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1",
            model: "qwen3.6-flash"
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
            .init("qwen3.6-flash", label: "Fast"),
            .init("qwen3.6-plus", label: "Balanced"),
            .init("qwen4-max", label: "Flagship")
        ]
    )

    public static let glmZhipu = AIProviderPreset(
        id: "glm-zhipu",
        title: "GLM / Zhipu",
        subtitle: "智谱 GLM / Z.ai 直连 · 支持国内/海外节点",
        setupHint: "Choose China (bigmodel.cn) or Global (z.ai) to match where your API key was created.",
        category: .official,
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
            .init("glm-5.4", label: "New")
        ]
    )

    public static let minimax = AIProviderPreset(
        id: "minimax",
        title: "MiniMax",
        subtitle: "MiniMax 官方直连 · 支持国内/海外节点",
        setupHint: "Choose China (minimaxi.com) or Global (minimax.io) to match your MiniMax account.",
        category: .official,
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
            .init("MiniMax-M3.1-Flash", label: "Lite")
        ]
    )

    public static let openRouter = AIProviderPreset(
        id: "openrouter",
        title: "OpenRouter",
        subtitle: "多模型聚合平台 · 一张 Key 用多家模型",
        setupHint: "Use one OpenRouter key to switch between DeepSeek, Gemini, Claude, and more.",
        category: .proxyAndCustom,
        iconSystemName: "arrow.triangle.branch",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://openrouter.ai/api/v1",
            model: "google/gemini-3.8-flash"
        ),
        recommendedModels: [
            .init("google/gemini-3.8-flash", label: "Fast"),
            .init("anthropic/claude-sonnet-5.5", label: "Quality"),
            .init("deepseek/deepseek-v4-pro-0813", label: "DeepSeek")
        ],
        defaultConsoleURLString: "https://openrouter.ai/settings/keys"
    )

    public static let siliconFlow = AIProviderPreset(
        id: "siliconflow",
        title: "SiliconFlow",
        subtitle: "硅基流动聚合平台 · 支持国内/海外节点",
        setupHint: "Choose China (.cn) or Global (.com) to match your SiliconFlow API key.",
        category: .proxyAndCustom,
        iconSystemName: "point.3.connected.trianglepath.dotted",
        configuration: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.siliconflow.cn/v1",
            model: "deepseek-ai/DeepSeek-V4.1-Flash"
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
            .init("deepseek-ai/DeepSeek-V4.1-Flash", label: "Fast"),
            .init("deepseek-ai/DeepSeek-V4-Pro", label: "Pro"),
            .init("Qwen/Qwen3-32B", label: "Qwen")
        ]
    )

    public static let custom = AIProviderPreset(
        id: "openai-compatible-custom",
        title: "Custom",
        subtitle: "手动接入中转站、内网网关或本地 Ollama",
        setupHint: "Use this when your provider gives you a custom Base URL and exact model name.",
        category: .proxyAndCustom,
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
        let preset = matchingPreset(for: copy)
        let trimmedModel = copy.model.trimmingCharacters(in: .whitespacesAndNewlines)
        if let replacement = preset.deprecatedModelAliases[trimmedModel] {
            copy.model = replacement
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
