import Foundation
import NativeSpeakerCore

struct AIServiceStatus {
    var mode: AIServiceMode
    var title: String
    var detail: String
    var systemImage: String
    var allowsLiveRequests: Bool

    var usesPreviewExplanations: Bool {
        mode == .demo || mode == .preview
    }

    static let demo = AIServiceStatus(
        mode: .demo,
        title: "Demo Mode",
        detail: "The sample article can use preview explanations while you try the reading flow.",
        systemImage: "play.circle",
        allowsLiveRequests: false
    )

    static let preview = AIServiceStatus(
        mode: .preview,
        title: "Preview Mode",
        detail: "This sample article can be explained without connecting a provider.",
        systemImage: "sparkles",
        allowsLiveRequests: false
    )

    static let liveReady = AIServiceStatus(
        mode: .live,
        title: "API Key Saved",
        detail: "Explain will try the selected AI provider. Use Check Connection to validate the setup.",
        systemImage: "checkmark.seal",
        allowsLiveRequests: true
    )

    static let missingKey = AIServiceStatus(
        mode: .missingKey,
        title: "Connect Live Explanations",
        detail: "Your imported reading needs a live provider so explanations stay tied to the real text.",
        systemImage: "key.slash",
        allowsLiveRequests: false
    )

    static func make(isDemoMode: Bool, isPreviewDocument: Bool, apiKey: String) -> AIServiceStatus {
        if !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .liveReady
        }
        if isPreviewDocument {
            return isDemoMode ? .demo : .preview
        }
        return .missingKey
    }
}

enum AIServiceMode {
    case demo
    case preview
    case live
    case missingKey
}

enum ExplanationFailureKind: String {
    case emptySelection = "Empty Selection"
    case selectionTooLarge = "Selection Too Large"
    case missingAPIKey = "Missing API Key"
    case requestFailed = "Request Failed"
    case parseFailed = "Parse Failed"
    case system = "System Error"

    init(error: any Error) {
        guard let aiError = error as? AIClientError else {
            self = .system
            return
        }

        switch aiError {
        case .emptySelection:
            self = .emptySelection
        case .missingAPIKey:
            self = .missingAPIKey
        case .invalidConfiguration:
            self = .system
        case .requestFailed:
            self = .requestFailed
        case .invalidResponse:
            self = .parseFailed
        }
    }
}

struct ExplanationFailure: Identifiable, Equatable {
    var id = UUID()
    var kind: ExplanationFailureKind
    var message: String
    var diagnostic: AIProviderDiagnostic?

    var title: String {
        diagnostic?.title ?? kind.rawValue
    }

    init(error: any Error) {
        self.kind = ExplanationFailureKind(error: error)
        self.message = error.localizedDescription
    }

    init(error: any Error, configuration: AIProviderConfiguration) {
        self.kind = ExplanationFailureKind(error: error)
        let diagnostic = AIProviderDiagnostics.diagnose(error, configuration: configuration)
        self.message = diagnostic.summary
        self.diagnostic = diagnostic
    }

    init(kind: ExplanationFailureKind, message: String) {
        self.kind = kind
        self.message = message
    }
}

enum AIConnectionCheckStatus: Equatable {
    case idle
    case checking
    case passed(Date)
    case failed(ExplanationFailure)

    var title: String {
        switch self {
        case .idle:
            "Not Checked"
        case .checking:
            "Checking..."
        case .passed:
            "Connection OK"
        case .failed(let failure):
            failure.title
        }
    }

    var detail: String {
        switch self {
        case .idle:
            "Run a check to verify the current AI path."
        case .checking:
            "Sending a small validation request."
        case .passed(let date):
            "Last checked \(date.formatted(date: .omitted, time: .shortened))."
        case .failed(let failure):
            failure.message
        }
    }
}
