import NativeSpeakerCore
import SwiftUI

struct LibrarySidebar: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        List(selection: $viewModel.selectedDocument) {
            Section("Library") {
                ForEach(viewModel.repository.documents) { document in
                    DocumentRow(document: document)
                        .tag(document as ReadingDocument?)
                }
                .onDelete { offsets in
                    for index in offsets {
                        let document = viewModel.repository.documents[index]
                        if viewModel.selectedDocument?.id == document.id {
                            viewModel.selectedDocument = document
                        }
                        try? viewModel.repository.deleteDocument(document)
                    }
                    viewModel.refresh()
                }
            }

            Section("Favorites") {
                ForEach(viewModel.repository.history.filter(\.isFavorite)) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.selectedText)
                            .font(.callout)
                            .lineLimit(2)
                        Text(item.createdAt, style: .date)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Library")
    }
}

private struct DocumentRow: View {
    let document: ReadingDocument

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: iconName)
                .frame(width: 20)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(document.title)
                    .lineLimit(1)
                Text("\(document.kind.displayName) · \(document.textMetrics.wordCount) words")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 3)
    }

    private var iconName: String {
        switch document.kind {
        case .text:
            "doc.text"
        case .image:
            "photo"
        case .pdf:
            "doc.richtext"
        }
    }
}
