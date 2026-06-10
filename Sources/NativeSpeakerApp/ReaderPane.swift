import NativeSpeakerCore
import SwiftUI

struct ReaderPane: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        Group {
            if let document = viewModel.selectedDocument {
                VStack(alignment: .leading, spacing: 0) {
                    ReaderHeader(document: document, viewModel: viewModel)
                    Divider()
                    documentBody(document)
                }
            } else {
                ContentUnavailableView(
                    "Import English Content",
                    systemImage: "text.book.closed",
                    description: Text("Paste text, import a screenshot, or add a PDF to start reading.")
                )
            }
        }
    }

    @ViewBuilder
    private func documentBody(_ document: ReadingDocument) -> some View {
        if document.kind == .pdf, let url = viewModel.fileURL(for: document) {
            PDFKitReadingView(url: url) { selectedText in
                viewModel.updateSelection(
                    text: selectedText,
                    context: selectedText.isEmpty ? document.textContent.prefixString(1200) : document.textContent.contextSnippet(around: selectedText)
                )
            }
        } else {
            SelectableReadingTextView(text: document.textContent) { selectedText, context in
                viewModel.updateSelection(text: selectedText, context: context)
            }
        }
    }
}

private struct ReaderHeader: View {
    let document: ReadingDocument
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(document.title)
                    .font(.headline)
                    .lineLimit(1)
                Text("\(document.kind.displayName) · \(document.textMetrics.formattedSummary) · \(document.createdAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if viewModel.isImporting {
                ProgressView()
                    .controlSize(.small)
            }

            Button(role: .destructive) {
                viewModel.deleteSelectedDocument()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .padding()
    }
}

private extension String {
    func contextSnippet(around selectedText: String, radius: Int = 700) -> String {
        guard let range = range(of: selectedText, options: [.caseInsensitive, .diacriticInsensitive]) else {
            return prefixString(radius * 2)
        }
        let lower = index(range.lowerBound, offsetBy: -radius, limitedBy: startIndex) ?? startIndex
        let upper = index(range.upperBound, offsetBy: radius, limitedBy: endIndex) ?? endIndex
        return String(self[lower..<upper])
    }

    func prefixString(_ maxLength: Int) -> String {
        String(prefix(maxLength))
    }
}
