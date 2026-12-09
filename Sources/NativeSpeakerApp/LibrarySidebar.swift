import NativeSpeakerCore
import SwiftUI

struct LibrarySidebar: View {
    @ObservedObject var viewModel: ReaderViewModel
    @State private var pendingDocumentDeletion: ReadingDocument?

    var body: some View {
        List {
            Section("Library") {
                if viewModel.repository.documents.isEmpty {
                    EmptySidebarRow(
                        title: "No documents yet",
                        detail: "Use the reader actions to add content.",
                        systemImage: "tray"
                    )
                } else {
                    ForEach(viewModel.repository.documents) { document in
                        DocumentRow(
                            document: document,
                            isSelected: viewModel.selectedDocument?.id == document.id
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.selectedDocument = document
                        }
                        .contextMenu {
                            Button(role: .destructive) {
                                pendingDocumentDeletion = document
                            } label: {
                                Label("Delete Document", systemImage: "trash")
                            }
                        }
                        .listRowBackground(viewModel.selectedDocument?.id == document.id ? Color.accentColor.opacity(0.12) : Color.clear)
                    }
                    .onDelete { offsets in
                        if let index = offsets.first,
                           viewModel.repository.documents.indices.contains(index) {
                            pendingDocumentDeletion = viewModel.repository.documents[index]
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
                        FavoriteSidebarRow(
                            item: item,
                            sourceSummary: viewModel.sourceSummary(for: item),
                            isSelected: viewModel.historyDetailItemID == item.id,
                            isSourceMissing: item.documentID != nil && viewModel.sourceDocument(for: item) == nil
                        ) {
                            viewModel.openHistoryItem(item, preferFavoritesFilter: true)
                        }
                    }
                }
            }
        }
        .listStyle(.sidebar)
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

private struct FavoriteSidebarRow: View {
    let item: LookupHistoryItem
    let sourceSummary: String
    let isSelected: Bool
    let isSourceMissing: Bool
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Image(systemName: isSelected ? "eye.fill" : "star.fill")
                        .font(.caption)
                        .foregroundStyle(isSelected ? Color.accentColor : .yellow)
                        .frame(width: 14)
                    Text(item.selectedText)
                        .font(.callout)
                        .fontWeight(isSelected ? .semibold : .regular)
                        .lineLimit(2)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.createdAt.formatted(date: .abbreviated, time: .omitted))
                    Text(isSelected ? "Viewing in Explain" : sourceSummary)
                        .lineLimit(1)
                        .foregroundStyle(isSourceMissing ? .orange : .secondary)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(isSelected ? Color.accentColor.opacity(0.12) : Color.clear)
        .help(helpText)
    }

    private var helpText: String {
        if isSourceMissing {
            return "Open saved explanation. The source document is no longer in the Library."
        }
        return "Open this favorite in Explain."
    }
}

private struct DocumentRow: View {
    let document: ReadingDocument
    var isSelected: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: iconName)
                .frame(width: 20)
                .foregroundStyle(isSelected ? .primary : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(document.title)
                    .lineLimit(1)
                    .fontWeight(isSelected ? .semibold : .regular)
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
