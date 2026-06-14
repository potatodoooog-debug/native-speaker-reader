import Foundation
import PDFKit

#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

public enum PDFTextExtractorError: Error, LocalizedError {
    case cannotOpenPDF

    public var errorDescription: String? {
        switch self {
        case .cannotOpenPDF:
            "The PDF could not be opened."
        }
    }
}

public enum PDFTextExtractionMethod: String, Codable, Equatable, Sendable {
    case textLayer
    case ocrFallback

    public var feedbackSummary: String {
        switch self {
        case .textLayer:
            "PDF text layer imported"
        case .ocrFallback:
            "PDF OCR fallback imported"
        }
    }
}

public struct PDFTextExtractionResult: Equatable, Sendable {
    public var text: String
    public var method: PDFTextExtractionMethod

    public init(text: String, method: PDFTextExtractionMethod) {
        self.text = text
        self.method = method
    }
}

public struct PDFTextExtractor: Sendable {
    private let ocrService: any OCRService

    public init(ocrService: any OCRService = VisionOCRService()) {
        self.ocrService = ocrService
    }

    public func extractText(from url: URL) async throws -> String {
        try await extract(from: url).text
    }

    public func extract(from url: URL) async throws -> PDFTextExtractionResult {
        guard let document = PDFDocument(url: url) else {
            throw PDFTextExtractorError.cannotOpenPDF
        }

        let embeddedText = (0..<document.pageCount)
            .compactMap { document.page(at: $0)?.string }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")

        if !embeddedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return PDFTextExtractionResult(text: embeddedText, method: .textLayer)
        }

        var pageTexts: [String] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index),
                  let image = page.thumbnail(of: CGSize(width: 1600, height: 2200), for: .mediaBox).cgImageForOCR else {
                continue
            }
            let text = try await ocrService.recognizeText(from: image)
            if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                pageTexts.append(text)
            }
        }
        return PDFTextExtractionResult(text: pageTexts.joined(separator: "\n\n"), method: .ocrFallback)
    }
}

#if os(macOS)
private extension NSImage {
    var cgImageForOCR: CGImage? {
        var rect = CGRect(origin: .zero, size: size)
        return cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }
}
#elseif os(iOS)
private extension UIImage {
    var cgImageForOCR: CGImage? {
        cgImage
    }
}
#endif
