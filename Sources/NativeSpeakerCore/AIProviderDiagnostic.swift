import Foundation

public struct AIProviderDiagnostic: Equatable, Sendable {
    public var title: String
    public var summary: String
    public var suggestions: [String]

    public init(title: String, summary: String, suggestions: [String]) {
        self.title = title
        self.summary = summary
        self.suggestions = suggestions
    }
}

public enum AIProviderDiagnostics {
    public static func diagnose(
        _ error: any Error,
        configuration: AIProviderConfiguration
    ) -> AIProviderDiagnostic {
        let configuration = configuration.normalized

        if let urlError = error as? URLError {
            return networkDiagnostic(urlError, configuration: configuration)
        }

        guard let aiError = error as? AIClientError else {
            return AIProviderDiagnostic(
                title: "System Error",
                summary: error.localizedDescription,
                suggestions: [
                    "Try the request again.",
                    "If it repeats, restart the app and re-check the provider connection."
                ]
            )
        }

        switch aiError {
        case .missingAPIKey:
            return AIProviderDiagnostic(
                title: "Missing API Key",
                summary: "Live explanations need a saved provider API key.",
                suggestions: [
                    "Open Settings and paste the API key for \(configuration.displayIdentity.providerName).",
                    "Click Check Connection after saving the key.",
                    "Leave the key field empty only when you want to keep an existing saved key."
                ]
            )

        case .invalidConfiguration(let message):
            return AIProviderDiagnostic(
                title: "Provider Setup Incomplete",
                summary: message,
                suggestions: invalidConfigurationSuggestions(for: configuration)
            )

        case .requestFailed(let statusCode, let message):
            return requestFailedDiagnostic(
                statusCode: statusCode,
                message: message,
                configuration: configuration
            )

        case .invalidResponse:
            return AIProviderDiagnostic(
                title: "Unexpected Provider Response",
                summary: "The provider responded, but the app could not read a structured explanation.",
                suggestions: [
                    "Try Check Connection once to confirm the selected model can return normal text.",
                    "If you use an OpenAI-compatible provider, try Chat Completions unless its docs explicitly support Responses.",
                    "Try a different model if this one often returns non-JSON or tool-call style output."
                ]
            )

        case .emptySelection:
            return AIProviderDiagnostic(
                title: "Empty Selection",
                summary: "Select a word, sentence, or paragraph before asking for an explanation.",
                suggestions: [
                    "Highlight the exact English you want explained.",
                    "Use a short selection first if the provider keeps timing out."
                ]
            )
        }
    }

    private static func requestFailedDiagnostic(
        statusCode: Int,
        message: String,
        configuration: AIProviderConfiguration
    ) -> AIProviderDiagnostic {
        let normalizedMessage = message.lowercased()

        if statusCode == 401 || statusCode == 403 || containsAny(normalizedMessage, ["api key", "apikey", "unauthorized", "forbidden", "auth", "permission"]) {
            return AIProviderDiagnostic(
                title: "API Key or Account Rejected",
                summary: "The provider rejected the saved key or account permission.",
                suggestions: [
                    "Check that the saved key belongs to \(configuration.displayIdentity.providerName).",
                    "Paste a fresh key in Settings if the old one was revoked or copied incorrectly.",
                    "Confirm the provider account has access to \(configuration.model)."
                ]
            )
        }

        if statusCode == 404 || containsAny(normalizedMessage, ["model", "not found", "does not exist", "unknown model"]) {
            return AIProviderDiagnostic(
                title: "Model or Endpoint Not Found",
                summary: "The provider could not find the selected model or endpoint.",
                suggestions: [
                    "Verify the exact model name: \(configuration.model).",
                    "Check the Base URL host: \(configuration.redactedEndpointSummary).",
                    "If the provider is OpenAI-compatible, confirm whether it expects Chat Completions or Responses."
                ]
            )
        }

        if statusCode == 400 || statusCode == 422 || containsAny(normalizedMessage, ["responses", "chat/completions", "unsupported", "invalid request", "messages", "input"]) {
            return AIProviderDiagnostic(
                title: "API Type May Not Match",
                summary: "The provider understood the request but rejected its shape.",
                suggestions: [
                    "Switch API type between Responses and Chat Completions in Connection Details.",
                    "For most OpenAI-compatible providers, start with Chat Completions.",
                    "Re-run Check Connection after changing the API type."
                ]
            )
        }

        if statusCode == 408 || statusCode == 429 || statusCode >= 500 || containsAny(normalizedMessage, ["timeout", "timed out", "rate limit", "overloaded", "temporarily unavailable"]) {
            return AIProviderDiagnostic(
                title: "Provider Temporarily Unavailable",
                summary: "The provider may be busy, rate-limited, or temporarily unreachable.",
                suggestions: [
                    "Wait a moment and try again.",
                    "Try a shorter text selection.",
                    "If this repeats, try another model or provider preset."
                ]
            )
        }

        return AIProviderDiagnostic(
            title: "Provider Request Failed",
            summary: "The provider returned HTTP \(statusCode): \(message)",
            suggestions: [
                "Open Settings and run Check Connection.",
                "Verify Base URL, API type, model name, and API key.",
                "If using a custom gateway, compare the app settings with the provider's API docs."
            ]
        )
    }

    private static func invalidConfigurationSuggestions(for configuration: AIProviderConfiguration) -> [String] {
        var suggestions: [String] = []
        if configuration.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            suggestions.append("Add the provider Base URL in Connection Details.")
        }
        if configuration.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            suggestions.append("Add the exact model name supported by the provider.")
        }
        suggestions.append("Use OpenAI defaults for official OpenAI, or Chat Completions for most compatible providers.")
        return suggestions
    }

    private static func containsAny(_ message: String, _ needles: [String]) -> Bool {
        needles.contains { message.contains($0) }
    }

    private static func networkDiagnostic(
        _ error: URLError,
        configuration: AIProviderConfiguration
    ) -> AIProviderDiagnostic {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
            return AIProviderDiagnostic(
                title: "Network or Base URL Problem",
                summary: "The app could not reach \(configuration.redactedEndpointSummary).",
                suggestions: [
                    "Check your internet connection.",
                    "Verify the provider Base URL in Connection Details.",
                    "If you use a local proxy or gateway, confirm it is running."
                ]
            )
        case .timedOut:
            return AIProviderDiagnostic(
                title: "Provider Request Timed Out",
                summary: "The provider did not respond before the request timed out.",
                suggestions: [
                    "Try again in a moment.",
                    "Try a shorter text selection.",
                    "If this repeats, try another model or provider preset."
                ]
            )
        case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate, .serverCertificateNotYetValid:
            return AIProviderDiagnostic(
                title: "Secure Connection Failed",
                summary: "The provider connection could not be trusted by macOS.",
                suggestions: [
                    "Use an https Base URL from the provider's official dashboard.",
                    "If this is a local gateway, check its certificate or use a valid local http endpoint.",
                    "Avoid copying Base URLs from untrusted sources."
                ]
            )
        default:
            return AIProviderDiagnostic(
                title: "Network Request Failed",
                summary: error.localizedDescription,
                suggestions: [
                    "Run Check Connection again.",
                    "Verify Base URL, API type, and model name.",
                    "If the provider status page reports an incident, wait and retry later."
                ]
            )
        }
    }
}
