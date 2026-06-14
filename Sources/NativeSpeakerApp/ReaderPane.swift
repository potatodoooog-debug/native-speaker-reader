import NativeSpeakerCore
import SwiftUI

struct ReaderPane: View {
    @ObservedObject var viewModel: ReaderViewModel
    var onPasteText: () -> Void = {}
    var onImportFile: () -> Void = {}

    var body: some View {
        Group {
            if let document = viewModel.selectedDocument {
                VStack(alignment: .leading, spacing: 0) {
                    ReaderHeader(document: document, viewModel: viewModel)
                    Divider()
                    documentBody(document)
                }
            } else {
                EmptyReaderView(
                    onLoadDemo: {
                        viewModel.loadDemoArticle()
                    },
                    onPasteText: onPasteText,
                    onImportFile: onImportFile
                )
            }
        }
    }

    @ViewBuilder
    private func documentBody(_ document: ReadingDocument) -> some View {
        if document.kind == .pdf, let url = viewModel.fileURL(for: document) {
            PDFKitReadingView(
                url: url,
                initialPageIndex: viewModel.pdfPageIndex(for: document),
                onPageChange: { pageIndex in
                    viewModel.updatePDFPageIndex(pageIndex, for: document)
                },
                onSelectionChange: { selectedText in
                    let selectionGuard = SelectionSizeGuard()
                    let guardResult = selectionGuard.result(for: selectedText)
                    guard !guardResult.isTooLarge else {
                        viewModel.rejectOversizedSelection(guardResult)
                        return
                    }
                    let cleanedSelection = PDFSelectionTextCleaner().clean(selectedText)
                    viewModel.updateSelection(
                        text: cleanedSelection,
                        context: cleanedSelection.isEmpty ? document.textContent.prefixString(1200) : document.textContent.contextSnippet(around: cleanedSelection)
                    )
                },
                onOversizedSelection: { guardResult in
                    viewModel.rejectOversizedSelection(guardResult)
                }
            )
        } else {
            SelectableReadingTextView(text: document.textContent) { selectedText, context in
                viewModel.updateSelection(text: selectedText, context: context)
            } onOversizedSelection: { guardResult in
                viewModel.rejectOversizedSelection(guardResult)
            }
        }
    }
}

private struct EmptyReaderView: View {
    let onLoadDemo: () -> Void
    let onPasteText: () -> Void
    let onImportFile: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            ContentUnavailableView(
                "Import English Content",
                systemImage: "text.book.closed",
                description: Text("Load the sample article, paste text, or import a screenshot/PDF to start reading.")
            )

            HStack(spacing: 10) {
                Button(action: onLoadDemo) {
                    Label("Load Demo Article", systemImage: "play.circle")
                }
                .buttonStyle(.borderedProminent)

                Button(action: onPasteText) {
                    Label("Paste Text", systemImage: "doc.text")
                }
                .buttonStyle(.bordered)

                Button(action: onImportFile) {
                    Label("Import File", systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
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

            if !viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Label(selectionStatusTitle, systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
                    .help("The selected text is ready in the Explain panel.")
            } else if viewModel.explanationFailure?.kind == .selectionTooLarge {
                Label("Selection too large", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .help("Select a shorter paragraph or a few sentences.")
            }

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

    private var selectionStatusTitle: String {
        if document.kind == .pdf {
            return "PDF selection ready"
        }
        return "Selection ready"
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
