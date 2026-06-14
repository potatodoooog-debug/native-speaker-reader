import AppKit
import Foundation
import NativeSpeakerCore
import PDFKit

@main
struct NativeSpeakerSmokeTests {
    @MainActor
    static func main() async throws {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "NativeSpeakerSmokeTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }

        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        let fixtures = try makeFixtures(in: root)
        let fileStore = FileStore(rootDirectory: root.appending(path: "Store", directoryHint: .isDirectory))
        let repository = LocalReadingRepository(fileStore: fileStore)
        let ocrService = VisionOCRService()
        let pdfExtractor = PDFTextExtractor(ocrService: ocrService)
        let aiClient = PreviewAIClient()

        print("Smoke test workspace: \(root.path)")

        let textDocument = try repository.addImportedDocument(
            title: "Smoke Text Article",
            kind: .text,
            text: try String(contentsOf: fixtures.textURL, encoding: .utf8),
            originalURL: fixtures.textURL
        )
        try check(textDocument.textContent.contains("coffee"), "Text fixture was not imported.")
        print("Text import passed.")

        let imageText = try await ocrService.recognizeText(from: fixtures.imageURL)
        try check(imageText.localizedCaseInsensitiveContains("native"), "OCR image text did not contain expected content.")
        let cleanedImageText = ScreenshotTextCleaner().clean(imageText).text
        try check(cleanedImageText.localizedCaseInsensitiveContains("native"), "Cleaned OCR image text did not contain expected content.")
        try check(!cleanedImageText.localizedCaseInsensitiveContains("translate post"), "Cleaned OCR image text kept social UI noise.")
        let imageDocument = try repository.addImportedDocument(
            title: "Smoke Screenshot",
            kind: .image,
            text: cleanedImageText,
            originalURL: fixtures.imageURL
        )
        try check(imageDocument.fileName?.hasSuffix(".png") == true, "Image import did not preserve file extension.")
        print("Image OCR import passed.")

        let pdfExtraction = try await pdfExtractor.extract(from: fixtures.pdfURL)
        try check(pdfExtraction.method == .textLayer, "PDF fixture should use embedded text extraction.")
        let pdfText = pdfExtraction.text
        try check(pdfText.localizedCaseInsensitiveContains("paragraph"), "PDF text did not contain expected content.")
        let pdfDocument = try repository.addImportedDocument(
            title: "Smoke PDF",
            kind: .pdf,
            text: pdfText,
            originalURL: fixtures.pdfURL
        )
        try check(pdfDocument.fileName?.hasSuffix(".pdf") == true, "PDF import did not preserve file extension.")
        print("PDF import passed.")

        let request = LookupRequest(
            selectedText: "make the next sentence easier",
            surroundingContext: textDocument.textContent,
            documentKind: textDocument.kind
        )
        let result = try await aiClient.explain(request, apiKey: "")
        try check(!result.chineseExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Preview explanation was empty.")

        let historyCount = repository.history.count
        let historyItem = try repository.recordLookup(document: textDocument, request: request, result: result)
        try check(repository.history.count == historyCount + 1, "Smoke lookup was not saved to history.")
        try check(repository.history.first?.id == historyItem.id, "Smoke lookup was not the newest history item.")
        try check(historyItem.documentID == textDocument.id, "Smoke lookup lost its document ID.")
        print("Preview explanation and history persistence passed.")

        let reloadedRepository = LocalReadingRepository(fileStore: fileStore)
        try check(reloadedRepository.documents.count == 3, "Reloaded smoke repository lost documents.")
        try check(reloadedRepository.history.first?.id == historyItem.id, "Reloaded smoke repository lost history.")
        print("Repository reload passed.")

        print("NativeSpeakerSmokeTests passed.")
    }

    private static func makeFixtures(in root: URL) throws -> SmokeFixtures {
        let textURL = root.appending(path: "smoke-article.txt")
        try smokeArticle.write(to: textURL, atomically: true, encoding: .utf8)

        let imageURL = root.appending(path: "smoke-screenshot.png")
        try makeFixtureImage(
            lines: [
                "Home",
                "For you",
                "Maya Chen",
                "@maya_chen",
                "Native speakers use context to make meaning clear.",
                "They give the listener something easy to respond to.",
                "12",
                "3.2K Views",
                "Reply",
                "Repost",
                "Like",
                "Translate post"
            ],
            url: imageURL
        )

        let pdfURL = root.appending(path: "smoke-article.pdf")
        try makeFixturePDF(text: "This PDF paragraph checks embedded text extraction.", url: pdfURL)

        return SmokeFixtures(textURL: textURL, imageURL: imageURL, pdfURL: pdfURL)
    }

    private static func makeFixtureImage(lines: [String], url: URL) throws {
        let size = CGSize(width: 1200, height: 820)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .left
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 38, weight: .regular),
            .foregroundColor: NSColor.black,
            .paragraphStyle: paragraphStyle
        ]
        let renderedText = lines.joined(separator: "\n")
        renderedText.draw(in: NSRect(x: 56, y: 80, width: 1088, height: 680), withAttributes: attributes)
        image.unlockFocus()

        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw SmokeTestFailure("Could not render smoke image fixture.")
        }

        try pngData.write(to: url, options: [.atomic])
    }

    private static func makeFixturePDF(text: String, url: URL) throws {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let page = PDFPage()
        let data = NSMutableData()

        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: nil, nil) else {
            throw SmokeTestFailure("Could not create smoke PDF context.")
        }

        context.beginPDFPage([kCGPDFContextMediaBox as String: pageBounds] as CFDictionary)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 18),
            .foregroundColor: NSColor.black
        ]
        text.draw(in: NSRect(x: 72, y: 640, width: 468, height: 80), withAttributes: attributes)

        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
        context.closePDF()

        let document = PDFDocument(data: data as Data) ?? PDFDocument()
        if document.pageCount == 0 {
            document.insert(page, at: 0)
        }
        try (document.dataRepresentation() ?? data as Data).write(to: url, options: [.atomic])
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw SmokeTestFailure(message)
        }
    }

    private static let smokeArticle = """
    Good reading practice is not about translating every word. It is about noticing how one sentence makes the next sentence easier.

    During a coffee break, a native speaker may say, "That meeting was a lot." The literal words are simple, but the phrase often carries emotion, fatigue, and shared context.
    """
}

private struct SmokeFixtures {
    var textURL: URL
    var imageURL: URL
    var pdfURL: URL
}

private struct SmokeTestFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}
