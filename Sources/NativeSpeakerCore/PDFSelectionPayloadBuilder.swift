import Foundation

public struct PDFSelectionPayload: Equatable, Sendable {
    public var selectedText: String
    public var surroundingContext: String

    public init(selectedText: String, surroundingContext: String) {
        self.selectedText = selectedText
        self.surroundingContext = surroundingContext
    }
}

public struct PDFSelectionPayloadBuilder: Sendable {
    private let cleaner: PDFSelectionTextCleaner

    public init(cleaner: PDFSelectionTextCleaner = PDFSelectionTextCleaner()) {
        self.cleaner = cleaner
    }

    public func payload(rawSelection: String, documentText: String, contextRadius: Int = 700) -> PDFSelectionPayload {
        payload(
            rawSelection: rawSelection,
            localContextText: nil,
            documentText: documentText,
            contextRadius: contextRadius
        )
    }

    public func payload(
        rawSelection: String,
        localContextText: String?,
        documentText: String,
        contextRadius: Int = 700
    ) -> PDFSelectionPayload {
        guard !rawSelection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return PDFSelectionPayload(selectedText: "", surroundingContext: "")
        }

        let cleanedSelection = cleaner.clean(rawSelection)
        let rawContext: String
        if let local = localContextText,
           !local.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let localSnippet = local.matchedContextSnippet(around: rawSelection, radius: contextRadius) {
            rawContext = localSnippet
        } else {
            rawContext = documentText.contextSnippet(around: rawSelection, radius: contextRadius)
        }
        return PDFSelectionPayload(
            selectedText: cleanedSelection,
            surroundingContext: cleaner.clean(rawContext)
        )
    }
}

private extension String {
    func matchedContextSnippet(around selectedText: String, radius: Int) -> String? {
        let trimmedSelection = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSelection.isEmpty else {
            return nil
        }

        let selectedRange = range(of: trimmedSelection, options: [.caseInsensitive, .diacriticInsensitive])
            ?? range(of: selectedText, options: [.caseInsensitive, .diacriticInsensitive])

        guard let selectedRange else {
            return nil
        }

        let lower = index(selectedRange.lowerBound, offsetBy: -radius, limitedBy: startIndex) ?? startIndex
        let upper = index(selectedRange.upperBound, offsetBy: radius, limitedBy: endIndex) ?? endIndex
        return String(self[lower..<upper])
    }

    func contextSnippet(around selectedText: String, radius: Int) -> String {
        if let matched = matchedContextSnippet(around: selectedText, radius: radius) {
            return matched
        }
        return prefixString(radius * 2)
    }

    func prefixString(_ maxLength: Int) -> String {
        String(prefix(maxLength))
    }
}
