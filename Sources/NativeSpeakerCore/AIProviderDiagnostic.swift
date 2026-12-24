import Foundation

public struct AIProviderDiagnostic: Equatable, Sendable {
    public var title: String
    public var summary: String
    public var suggestions: [String]
    public var rawDetail: String?
    public var suggestedModel: String?

    public init(
        title: String,
        summary: String,
        suggestions: [String],
        rawDetail: String? = nil,
        suggestedModel: String? = nil
    ) {
        self.title = title
        self.summary = summary
        self.suggestions = suggestions
        self.rawDetail = rawDetail
        self.suggestedModel = suggestedModel
    }
}

public enum AIProviderDiagnostics {
    public static func diagnose(
        _ error: any Error,
        configuration: AIProviderConfiguration,
        presetID: String? = nil
    ) -> AIProviderDiagnostic {
        let configuration = configuration.normalized
        let preset = presetID.flatMap(AIProviderPreset.preset(id:))
            ?? AIProviderPreset.matchingPreset(for: configuration)
        let providerName = preset.title

        if KeychainError.isAccessDenied(error) {
            return AIProviderDiagnostic(
                title: "钥匙串访问暂未授权",
                summary: "已保存的 API Key 仍在钥匙串中，并未丢失；只需重新点击允许即可继续使用。",
                suggestions: [
                    "在系统密码框输入 Mac 开机密码后，请点击弹窗最左侧「始终允许」（直接按回车「允许」仅当次有效）。",
                    "点击「重新授权并精讲」或「重新授权解锁」即可原地恢复。",
                    "如需更新版本后不再反复弹窗，可前往 Settings > General > Updates 开启「升级免密保护」。"
                ],
                rawDetail: sanitizedRawDetail(error.localizedDescription)
            )
        }

        if let urlError = error as? URLError {
            return networkDiagnostic(urlError, configuration: configuration)
        }

        guard let aiError = error as? AIClientError else {
            return AIProviderDiagnostic(
                title: "系统异常",
                summary: "请求未能正常完成。",
                suggestions: [
                    "请稍后重试一次。",
                    "如果重复发生，可在设置中重新点击「Test & Activate」检查连接。"
                ],
                rawDetail: sanitizedRawDetail(error.localizedDescription)
            )
        }

        switch aiError {
        case .missingAPIKey:
            return AIProviderDiagnostic(
                title: "缺少 API Key",
                summary: "需要先填写 \(providerName) 的 API Key 才能启用实时精讲。",
                suggestions: [
                    "在 API Key 输入框粘贴 \(providerName) 的密钥。",
                    "点击「Test & Activate」验证并一键启用。"
                ]
            )

        case .invalidConfiguration(let message):
            return AIProviderDiagnostic(
                title: "连接参数未填完整",
                summary: invalidConfigurationSummary(for: configuration),
                suggestions: invalidConfigurationSuggestions(for: configuration),
                rawDetail: sanitizedRawDetail(message)
            )

        case .requestFailed(let statusCode, let message):
            return requestFailedDiagnostic(
                statusCode: statusCode,
                message: message,
                configuration: configuration,
                preset: preset
            )

        case .invalidResponse:
            return AIProviderDiagnostic(
                title: "返回内容无法解析",
                summary: "服务商已响应，但没有返回可读取的文本内容。",
                suggestions: [
                    "在设置中点击「Test & Activate」确认所选模型可正常返回文本。",
                    "如为第三方兼容接口，可在底部 Advanced 中确认协议是否为「Chat Completions」。",
                    "可尝试换用下方推荐模型胶囊中的主流模型重试。"
                ]
            )

        case .emptySelection:
            return AIProviderDiagnostic(
                title: "未选中任何英文内容",
                summary: "请先在阅读区选中要精讲的单词、句子或段落。",
                suggestions: [
                    "在正文或 PDF 中划选需要解析的英文内容。",
                    "建议每次选中一段或几句话，解析更稳更快。"
                ]
            )
        }
    }

    private static func requestFailedDiagnostic(
        statusCode: Int,
        message: String,
        configuration: AIProviderConfiguration,
        preset: AIProviderPreset
    ) -> AIProviderDiagnostic {
        let normalizedMessage = message.lowercased()
        let rawDetail = sanitizedRawDetail(message)
        let providerName = preset.title

        // Case A: Balance / Quota (402 or specific balance/quota keywords on non-5xx responses)
        if statusCode == 402 || (statusCode < 500 && containsAny(normalizedMessage, [
            "insufficient balance",
            "account balance",
            "credit balance",
            "no balance",
            "out of balance",
            "insufficient_quota",
            "exceeded your current quota",
            "arrears",
            "billing hard limit"
        ])) {
            return AIProviderDiagnostic(
                title: "账户余额或 API 额度不足 (\(statusCode))",
                summary: "\(providerName) 返回额度不足（注意：网页端会员与 API 账户余额通常分开计费）。",
                suggestions: [
                    "前往 \(providerName) 开放平台控制台确认 API 账户余额或免费额度。",
                    "充值或开启额度后，回到此处点击「Test & Activate」重试。"
                ],
                rawDetail: rawDetail
            )
        }

        // Case B: Auth / Region mismatch
        if statusCode == 401 || statusCode == 403 || containsAny(normalizedMessage, [
            "invalid api key",
            "incorrect api key",
            "authentication",
            "unauthorized",
            "forbidden",
            "permission",
            "api_key"
        ]) {
            var suggestions: [String] = []
            if preset.regions.count > 1 {
                suggestions.append("该平台区分「China（国内站）」与「Global（海外站）」，两边密钥互不通用，请尝试点击右上角切换节点后再测。")
            }
            suggestions.append("检查粘贴的 API Key 是否完整、未混入其他平台的密钥。")
            let modelLabel = configuration.model.isEmpty ? "当前模型" : configuration.model
            suggestions.append("确认该账号已开通模型「\(modelLabel)」的调用权限。")

            return AIProviderDiagnostic(
                title: "API Key 无效或无访问权限 (\(statusCode))",
                summary: "\(providerName) 拒绝了当前密钥或账号权限。",
                suggestions: suggestions,
                rawDetail: rawDetail
            )
        }

        // Case C: Model or Endpoint Not Found / Unsupported
        if statusCode == 404 || containsAny(normalizedMessage, [
            "model not exist",
            "does not exist",
            "unknown model",
            "unknown_model",
            "model_not_found",
            "not found",
            "invalid model",
            "supported api model",
            "supported model",
            "unsupported model",
            "model is not supported"
        ]) {
            let recommendedDefault = preset.configuration.model
            let suggestedModel: String?
            let suggestions: [String]
            if !preset.requiresManualConnectionDetails,
               !recommendedDefault.isEmpty,
               configuration.model != recommendedDefault {
                suggestedModel = recommendedDefault
                suggestions = [
                    "官方可用默认模型为「\(recommendedDefault)」，点击上方按钮可一键切换并重测。",
                    "也可点击模型框右侧「Models ▾」或「Sync」选择账号可用模型。"
                ]
            } else {
                suggestedModel = nil
                suggestions = [
                    "点击模型框右侧的「Models ▾」或「Sync」同步账号可用模型，或直接点选下方推荐模型胶囊。",
                    "若修改过高级连接参数，可在底部 Advanced 中点击「Reset Default」恢复官方默认地址。"
                ]
            }

            return AIProviderDiagnostic(
                title: "模型名称不受支持或不存在 (\(statusCode))",
                summary: "\(providerName) 不支持模型「\(configuration.model)」，或接口路径有误。",
                suggestions: suggestions,
                rawDetail: rawDetail,
                suggestedModel: suggestedModel
            )
        }

        // Case D: Request Shape / Protocol Mismatch
        if statusCode == 400 || statusCode == 422 {
            var suggestions: [String] = []
            if configuration.endpointKind == .responses {
                suggestions.append("大多数第三方兼容服务商不支持 OpenAI Responses，请在底部 Advanced 中将协议切换为「Chat Completions」。")
            } else {
                suggestions.append("检查当前模型名「\(configuration.model)」是否支持普通对话生成，或换用下方推荐模型胶囊重试。")
                suggestions.append("查看下方服务商原始报错详情定位具体参数问题。")
            }

            return AIProviderDiagnostic(
                title: "请求参数或协议不匹配 (\(statusCode))",
                summary: "服务商已收到请求，但拒绝了当前请求格式或模型参数。",
                suggestions: suggestions,
                rawDetail: rawDetail
            )
        }

        // Case E: Rate Limit / Server Busy
        if statusCode == 408 || statusCode == 429 || statusCode >= 500 {
            return AIProviderDiagnostic(
                title: "服务商限流或暂时繁忙 (\(statusCode))",
                summary: "请求过于频繁（429）或服务商节点暂时拥堵。",
                suggestions: [
                    "稍等几秒后重试，或在阅读器中框选更短的句子。",
                    "若持续发生，可在左侧切换另一个已配置的服务商。"
                ],
                rawDetail: rawDetail
            )
        }

        return AIProviderDiagnostic(
            title: "服务商请求失败 (\(statusCode))",
            summary: "\(providerName) 返回 HTTP \(statusCode) 错误，请查看下方原始报错详情。",
            suggestions: [
                "打开设置并点击「Test & Activate」重新校验配置。",
                "确认 Base URL、协议类型、Model 名称和 API Key 均与服务商文档一致。"
            ],
            rawDetail: rawDetail
        )
    }

    private static func invalidConfigurationSummary(for configuration: AIProviderConfiguration) -> String {
        let missingBaseURL = configuration.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let missingModel = configuration.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        if missingBaseURL && missingModel {
            return "尚未填写接口地址（Base URL）和模型名称（Model）。"
        }
        if missingBaseURL {
            return "尚未填写有效的接口地址（Base URL）。"
        }
        if missingModel {
            return "尚未填写模型名称（Model）。"
        }
        return "Base URL 格式无效，需要以 http:// 或 https:// 开头。"
    }

    private static func invalidConfigurationSuggestions(for configuration: AIProviderConfiguration) -> [String] {
        var suggestions: [String] = []
        if configuration.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            suggestions.append("在底部 Advanced 中填写服务商提供的 Base URL。")
        } else {
            suggestions.append("确认 Base URL 以 https:// 或 http:// 开头且域名拼写正确。")
        }
        if configuration.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            suggestions.append("在 Model 输入框填写服务商支持的模型名（或点击 Models ▾ / Sync 同步）。")
        }
        suggestions.append("第三方兼容接口优先使用「Chat Completions」协议。")
        return suggestions
    }

    private static func networkDiagnostic(
        _ error: URLError,
        configuration: AIProviderConfiguration
    ) -> AIProviderDiagnostic {
        let rawDetail = sanitizedRawDetail(error.localizedDescription)
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
            return AIProviderDiagnostic(
                title: "网络或接口地址无法连接",
                summary: "无法连接到 \(configuration.redactedEndpointSummary)。",
                suggestions: [
                    "检查本机网络连接或代理状态是否正常。",
                    "展开底部 Advanced 检查 Base URL 域名是否拼写正确。",
                    "如使用本地代理或中转服务，请确认服务已启动。"
                ],
                rawDetail: rawDetail
            )
        case .timedOut:
            return AIProviderDiagnostic(
                title: "连接超时",
                summary: "服务商在超时时间内未返回响应。",
                suggestions: [
                    "请稍等片刻后重试。",
                    "可尝试在阅读器中框选更短的句子，或切换延迟更低的节点/服务商。"
                ],
                rawDetail: rawDetail
            )
        case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate, .serverCertificateNotYetValid:
            return AIProviderDiagnostic(
                title: "安全证书校验失败",
                summary: "macOS 无法验证该接口地址的 HTTPS 安全证书。",
                suggestions: [
                    "请优先使用服务商官方提供的 https:// 地址。",
                    "如连接本地中转服务，请检查本地证书或改用合法的本地 http:// 地址。"
                ],
                rawDetail: rawDetail
            )
        default:
            return AIProviderDiagnostic(
                title: "网络请求失败",
                summary: "网络请求未能完成，请检查网络或接口配置。",
                suggestions: [
                    "点击「Test & Activate」重新测试连接。",
                    "检查 Base URL、协议类型与当前网络代理设置。"
                ],
                rawDetail: rawDetail
            )
        }
    }

    private static func sanitizedRawDetail(_ message: String) -> String? {
        let redacted = AISecretRedactor.redact(message)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !redacted.isEmpty else {
            return nil
        }
        if redacted.count <= 400 {
            return redacted
        }
        return String(redacted.prefix(400))
    }

    private static func containsAny(_ message: String, _ needles: [String]) -> Bool {
        needles.contains { message.contains($0) }
    }
}
