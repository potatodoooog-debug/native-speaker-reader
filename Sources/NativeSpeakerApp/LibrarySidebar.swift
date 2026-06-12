import NativeSpeakerCore
import SwiftUI

struct LibrarySidebar: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        List(selection: $viewModel.selectedDocument) {
            Section("Library") {
                if viewModel.repository.documents.isEmpty {
                    EmptySidebarRow(
                        title: "No documents yet",
                        detail: "Use the reader actions to add content.",
                        systemImage: "tray"
                    )
                } else {
                    ForEach(viewModel.repository.documents) { document in
                        DocumentRow(document: document)
                            .tag(document as ReadingDocument?)
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            let document = viewModel.repository.documents[index]
                            try? viewModel.repository.deleteDocument(document)
                        }
                        viewModel.refresh()
                        if let selectedDocument = viewModel.selectedDocument,
                           !viewModel.repository.documents.contains(where: { $0.id == selectedDocument.id }) {
                            viewModel.selectedDocument = viewModel.repository.documents.first
                        }
                    }
                }
            }

            Section("Favorites") {
                let favorites = viewModel.repository.history.filter(\.isFavorite)
                if favorites.isEmpty {
                    EmptySidebarRow(
                        title: "No favorites yet",
                        detail: "Star saved explanations to collect them.",
                        systemImage: "star"
                    )
                } else {
                    ForEach(favorites) { item in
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
        }
        .navigationTitle("Library")
    }
}

private struct EmptySidebarRow: View {
    let title: String
    let detail: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: systemImage)
                .frame(width: 20)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 3)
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
