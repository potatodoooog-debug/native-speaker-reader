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
        detail: "Preview explanations without a saved API key.",
        systemImage: "play.circle",
        allowsLiveRequests: false
    )

    static let preview = AIServiceStatus(
        mode: .preview,
        title: "Preview Mode",
        detail: "Sample article uses preview explanations without a saved API key.",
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
        title: "Missing API Key",
        detail: "Save provider settings and an API key to use live explanations.",
        systemImage: "key.slash",
        allowsLiveRequests: false
    )
}

enum AIServiceMode {
    case demo
    case preview
    case live
    case missingKey
}

enum ExplanationFailureKind: String {
    case emptySelection = "Empty Selection"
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
