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
                revealRequest: viewModel.pendingPDFPageReveal,
                onPageChange: { pageIndex in
                    viewModel.updatePDFPageIndex(pageIndex, for: document)
                },
                onSelectionChange: { snapshot in
                    let selectionGuard = SelectionSizeGuard()
                    let guardResult = selectionGuard.result(for: snapshot.rawSelection)
                    guard !guardResult.isTooLarge else {
                        viewModel.rejectOversizedSelection(guardResult)
                        return
                    }
                    let payload = PDFSelectionPayloadBuilder().payload(
                        rawSelection: snapshot.rawSelection,
                        localContextText: snapshot.pageContextWindow,
                        documentText: document.textContent
                    )
                    let pageIndex = snapshot.pageIndex ?? viewModel.pdfPageIndex(for: document)
                    viewModel.updateSelection(
                        text: payload.selectedText,
                        context: payload.surroundingContext,
                        sourceAnchor: SourceAnchor.pdfPage(pageIndex, selectedText: payload.selectedText)
                    )
                },
                onOversizedSelection: { guardResult in
                    viewModel.rejectOversizedSelection(guardResult)
                },
                onPageCountResolved: { pageCount in
                    viewModel.updatePDFPageCount(pageCount, for: document.id)
                }
            )
        } else {
            SelectableReadingTextView(
                documentID: document.id,
                text: document.textContent,
                revealRequest: viewModel.pendingTextReveal,
                initialScrollFraction: viewModel.textScrollFraction(for: document)
            ) { selectedText, context, range in
                viewModel.updateSelection(
                    text: selectedText,
                    context: context,
                    sourceAnchor: SourceAnchor.textRange(range, selectedText: selectedText)
                )
            } onOversizedSelection: { guardResult in
                viewModel.rejectOversizedSelection(guardResult)
            } onScrollChange: { fraction in
                viewModel.updateTextScrollFraction(fraction, for: document)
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
    @State private var pendingDocumentDeletion: ReadingDocument?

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
                pendingDocumentDeletion = document
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .padding()
        .confirmationDialog(
            "Delete this document?",
            isPresented: Binding(
                get: { pendingDocumentDeletion != nil },
                set: { if !$0 { pendingDocumentDeletion = nil } }
            ),
            presenting: pendingDocumentDeletion
        ) { doc in
            Button("Delete Document", role: .destructive) {
                viewModel.deleteDocument(doc)
            }
            Button("Cancel", role: .cancel) {}
        } message: { doc in
            Text("This removes \"\(doc.title)\" from your Library. Saved History and Favorites will remain.")
        }
    }

    private var selectionStatusTitle: String {
        if document.kind == .pdf {
            return "PDF selection ready"
        }
        return "Selection ready"
    }
}
