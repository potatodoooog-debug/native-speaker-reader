import Foundation
import NativeSpeakerCore
import PDFKit
import Darwin

@main
struct NativeSpeakerPDFRegression {
    static func main() {
        do {
            try run()
        } catch {
            fputs("NativeSpeakerPDFRegression failed: \(error)\n", stderr)
            exit(1)
        }
    }

    private static func run() throws {
        let pdfURL = try resolvePDFURL()
        guard let document = PDFDocument(url: pdfURL) else {
            throw PDFRegressionFailure("Could not open PDF at \(pdfURL.path).")
        }

        let pages = (0..<document.pageCount).compactMap { index -> PageText? in
            guard let text = document.page(at: index)?.string,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return nil
            }
            return PageText(index: index, text: text)
        }
        let documentText = pages.map(\.text).joined(separator: "\n\n")

        try check(!documentText.isEmpty, "PDF text layer was empty.")

        let quotedTSaid = matches(pattern: #"(^|[\n\r"“])T\s+said\b"#, pages: pages)
        let quotedITMean = matches(pattern: #"(^|[\n\r"“])IT\s+mean\b"#, pages: pages)
        let ordinaryLeadingA = matches(pattern: #"(?m)^\s*a\s*$[\n\r]+(?!["“](?:T'm|Tt|T\s+said)\b)"#, pages: pages)
        let multilineLongshoreman = matches(pattern: #"(?m)^["“]What do you do\?[”"]\s*$[\n\r]+^\s*a\s*$[\n\r]+^["“]T['’]m a longshoreman\.[”"]"#, pages: pages)

        try check(!quotedTSaid.isEmpty, "Real PDF sample did not contain quoted T said artifact.")
        try check(!quotedITMean.isEmpty, "Real PDF sample did not contain quoted IT mean artifact.")
        try check(!ordinaryLeadingA.isEmpty, "Real PDF sample did not contain ordinary leading a negative case.")
        try check(!multilineLongshoreman.isEmpty, "Real PDF sample did not contain the multiline longshoreman artifact.")

        let tSaidPayload = try payload(for: quotedTSaid[0], documentText: documentText)
        try check(tSaidPayload.selectedText.contains("I said"), "T said artifact was not cleaned in selected text.")
        try check(!tSaidPayload.selectedText.contains("T said"), "T said artifact remained in selected text.")
        try check(tSaidPayload.surroundingContext.contains("I said"), "T said artifact was not cleaned in context.")
        try check(tSaidPayload.surroundingContext.count <= 1_600, "T said context was unexpectedly large.")

        let itMeanPayload = try payload(for: quotedITMean[0], documentText: documentText)
        try check(itMeanPayload.selectedText.contains("I mean"), "IT mean artifact was not cleaned in selected text.")
        try check(!itMeanPayload.selectedText.contains("IT mean"), "IT mean artifact remained in selected text.")
        try check(itMeanPayload.surroundingContext.contains("I mean"), "IT mean artifact was not cleaned in context.")

        let ordinaryALine = ordinaryLeadingA[0].snippet.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedOrdinaryA = PDFSelectionTextCleaner().clean(ordinaryALine)
        try check(cleanedOrdinaryA == ordinaryALine, "Ordinary leading a negative case was rewritten.")
        try check(
            PDFSelectionTextCleaner().clean("""
            a
            “T’m a longshoreman.”
            """) == "“I’m a longshoreman.”",
            "Manual curly-apostrophe leading glyph sample was not cleaned."
        )
        let longshoremanPayload = try payload(for: multilineLongshoreman[0], documentText: documentText)
        try check(longshoremanPayload.selectedText.contains("What do you do?"), "Multiline longshoreman selection lost the first quoted line.")
        try check(longshoremanPayload.selectedText.contains("I’m a longshoreman"), "Multiline longshoreman selection did not repair T’m.")
        try check(!longshoremanPayload.selectedText.contains("\na\n"), "Multiline longshoreman selection kept the standalone a artifact.")

        let guardResult = SelectionSizeGuard().result(characterCount: documentText.count)
        try check(guardResult.isTooLarge, "Full PDF text should trigger Selection Too Large guard.")

        print("NativeSpeakerPDFRegression passed.")
        print("PDF: \(pdfURL.lastPathComponent)")
        print("Pages: \(document.pageCount)")
        print("Text characters: \(documentText.count)")
        print("quoted T said artifacts: \(quotedTSaid.count)")
        print("quoted IT mean artifacts: \(quotedITMean.count)")
        print("multiline longshoreman artifacts: \(multilineLongshoreman.count)")
        print("ordinary leading a negative cases: \(ordinaryLeadingA.count)")
        print("Manual page hints: quoted T said page \(quotedTSaid[0].displayPage), quoted IT mean page \(quotedITMean[0].displayPage), longshoreman page \(multilineLongshoreman[0].displayPage)")
        print("Manual gate: verify mouse selection and Command+A behavior in the app.")
    }

    private static func resolvePDFURL() throws -> URL {
        if let argument = CommandLine.arguments.dropFirst().first {
            return URL(fileURLWithPath: NSString(string: argument).expandingTildeInPath)
        }

        let importsDirectory = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/NativeSpeakerReader/Imports", directoryHint: .isDirectory)
        let pdfs = (try? FileManager.default.contentsOfDirectory(
            at: importsDirectory,
            includingPropertiesForKeys: nil
        )) ?? []

        if let pdf = pdfs.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }).first(where: { $0.pathExtension.lowercased() == "pdf" }) {
            return pdf
        }

        throw PDFRegressionFailure("No local PDF found in \(importsDirectory.path). Pass a PDF path as the first argument.")
    }

    private static func matches(pattern: String, pages: [PageText]) -> [PDFMatch] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return []
        }

        return pages.flatMap { page -> [PDFMatch] in
            let range = NSRange(page.text.startIndex..<page.text.endIndex, in: page.text)
            return regex.matches(in: page.text, range: range).compactMap { match in
                guard let textRange = Range(match.range, in: page.text) else {
                    return nil
                }
                return PDFMatch(pageIndex: page.index, snippet: String(page.text[textRange]))
            }
        }
    }

    private static func payload(for match: PDFMatch, documentText: String) throws -> PDFSelectionPayload {
        let payload = PDFSelectionPayloadBuilder().payload(
            rawSelection: match.snippet,
            documentText: documentText,
            contextRadius: 700
        )
        try check(!payload.selectedText.isEmpty, "Payload selected text was empty.")
        try check(!payload.surroundingContext.isEmpty, "Payload context was empty.")
        return payload
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw PDFRegressionFailure(message)
        }
    }
}

private struct PageText {
    var index: Int
    var text: String
}

private struct PDFMatch {
    var pageIndex: Int
    var snippet: String

    var displayPage: Int {
        pageIndex + 1
    }
}

private struct PDFRegressionFailure: Error, CustomStringConvertible {
    var description: String

    init(_ description: String) {
        self.description = description
    }
}
