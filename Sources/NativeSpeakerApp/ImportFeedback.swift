import NativeSpeakerCore

struct ImportFeedback: Equatable {
    var title: String
    var detail: String
    var systemImage: String
    var kind: Kind

    enum Kind: Equatable {
        case general
        case importResult
        case cleanup
    }

    static func general(_ message: String, systemImage: String = "checkmark.circle", kind: Kind = .general) -> ImportFeedback {
        ImportFeedback(
            title: message,
            detail: "",
            systemImage: systemImage,
            kind: kind
        )
    }

    static func imported(
        document: ReadingDocument,
        cleaningResult: ScreenshotTextCleaningResult? = nil,
        pdfExtractionResult: PDFTextExtractionResult? = nil
    ) -> ImportFeedback {
        if let cleaningResult, cleaningResult.didClean {
            return ImportFeedback(
                title: "Imported \(document.title)",
                detail: "\(cleaningResult.feedbackSummary ?? "Cleaned screenshot text") · \(document.textMetrics.formattedSummary)",
                systemImage: "wand.and.stars",
                kind: .cleanup
            )
        }

        if let pdfExtractionResult {
            return ImportFeedback(
                title: "Imported \(document.title)",
                detail: "\(pdfExtractionResult.method.feedbackSummary) · \(document.textMetrics.formattedSummary)",
                systemImage: pdfExtractionResult.method == .textLayer ? "doc.text.magnifyingglass" : "text.viewfinder",
                kind: .importResult
            )
        }

        return ImportFeedback(
            title: "Imported \(document.title)",
            detail: document.textMetrics.formattedSummary,
            systemImage: "checkmark.circle",
            kind: .importResult
        )
    }
}
