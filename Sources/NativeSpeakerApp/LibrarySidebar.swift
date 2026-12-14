import NativeSpeakerCore
import SwiftUI

struct LibrarySidebar: View {
    @ObservedObject var viewModel: ReaderViewModel
    @State private var pendingDocumentRename: ReadingDocument?
    @State private var pendingDocumentDeletion: ReadingDocument?

    var body: some View {
        let documentIDs = Set(viewModel.repository.documents.map(\.id))
        let favoriteItems = viewModel.repository.history.filter(\.isFavorite)
        let favoritesByDocumentID = Dictionary(grouping: favoriteItems.compactMap { item -> (UUID, LookupHistoryItem)? in
            guard let docID = item.documentID, documentIDs.contains(docID) else {
                return nil
            }
            return (docID, item)
        }, by: \.0).mapValues { $0.map(\.1) }
        let orphanedFavorites = favoriteItems.filter { item in
            guard let docID = item.documentID else {
                return true
            }
            return !documentIDs.contains(docID)
        }

        List {
            Section {
                if viewModel.repository.documents.isEmpty {
                    EmptySidebarRow(
                        title: "No documents yet",
                        detail: "Use the reader actions to add content.",
                        systemImage: "tray"
                    )
                } else {
                    ForEach(viewModel.repository.documents) { document in
                        let docFavorites = favoritesByDocumentID[document.id] ?? []
                        let isExpanded = !docFavorites.isEmpty && viewModel.isFavoritesExpanded(for: document.id)

                        DocumentRow(
                            document: document,
                            isSelected: viewModel.selectedDocument?.id == document.id,
                            favoriteCount: docFavorites.count,
                            isFavoritesExpanded: isExpanded,
                            onSelectDocument: {
                                viewModel.selectedDocument = document
                            },
                            onToggleFavorites: {
                                viewModel.toggleFavoritesExpanded(for: document.id)
                            }
                        )
                        .contextMenu {
                            if !docFavorites.isEmpty {
                                Button {
                                    viewModel.toggleFavoritesExpanded(for: document.id)
                                } label: {
                                    Label(
                                        isExpanded ? "Collapse Favorites" : "Show Favorites (\(docFavorites.count))",
                                        systemImage: isExpanded ? "chevron.up" : "star"
                                    )
                                }
                                Divider()
                            }
                            Button {
                                pendingDocumentRename = document
                            } label: {
                                Label("Rename...", systemImage: "pencil")
                            }
                            Divider()
                            Button(role: .destructive) {
                                pendingDocumentDeletion = document
                            } label: {
                                Label("Delete Document", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDocumentDeletion = document
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .listRowBackground(viewModel.selectedDocument?.id == document.id ? Color.accentColor.opacity(0.12) : Color.clear)

                        if isExpanded {
                            ForEach(docFavorites) { item in
                                FavoriteSidebarRow(
                                    item: item,
                                    detailLine: viewModel.historyDetailItemID == item.id ? "Viewing in Explain" : nil,
                                    isSelected: viewModel.historyDetailItemID == item.id,
                                    isSourceMissing: false,
                                    onOpen: {
                                        viewModel.openHistoryItem(item, preferFavoritesFilter: true)
                                    }
                                )
                                .padding(.leading, 18)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        viewModel.toggleFavorite(item)
                                    } label: {
                                        Label("Remove Favorite", systemImage: "star.slash")
                                    }
                                }
                            }
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Library")
                    Spacer()
                    if viewModel.hasAnyExpandedSidebarFavorites {
                        Button("Collapse All") {
                            viewModel.collapseAllSidebarFavorites()
                        }
                        .buttonStyle(.plain)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .help("Collapse all expanded book favorites.")
                    }
                }
            }

            if !orphanedFavorites.isEmpty {
                Section {
                    if viewModel.isRemovedSourcesExpanded {
                        ForEach(orphanedFavorites) { item in
                            FavoriteSidebarRow(
                                item: item,
                                detailLine: viewModel.historyDetailItemID == item.id ? "Viewing in Explain" : viewModel.sourceSummary(for: item),
                                isSelected: viewModel.historyDetailItemID == item.id,
                                isSourceMissing: item.documentID != nil && viewModel.sourceDocument(for: item) == nil,
                                onOpen: {
                                    viewModel.openHistoryItem(item, preferFavoritesFilter: true)
                                }
                            )
                            .contextMenu {
                                Button(role: .destructive) {
                                    viewModel.toggleFavorite(item)
                                } label: {
                                    Label("Remove Favorite", systemImage: "star.slash")
                                }
                            }
                        }
                    }
                } header: {
                    Button {
                        viewModel.toggleRemovedSourcesExpanded()
                    } label: {
                        HStack(spacing: 6) {
                            Text("Removed Sources")
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.yellow)
                                Text("\(orphanedFavorites.count)")
                                    .font(.caption2.monospacedDigit())
                                Image(systemName: viewModel.isRemovedSourcesExpanded ? "chevron.down" : "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary.opacity(0.6), in: Capsule())
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(viewModel.isRemovedSourcesExpanded ? "Collapse removed-source favorites." : "Show \(orphanedFavorites.count) favorites from removed documents.")
                }
            }
        }
        .listStyle(.sidebar)
        .sheet(item: $pendingDocumentRename) { doc in
            RenameDocumentSheet(document: doc) { newTitle in
                viewModel.renameDocument(doc, title: newTitle)
            }
        }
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
    let detailLine: String?
    let isSelected: Bool
    let isSourceMissing: Bool
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 4) {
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
                    if let detailLine {
                        Text(detailLine)
                            .lineLimit(1)
                            .foregroundStyle(isSelected ? Color.accentColor : (isSourceMissing ? .orange : .secondary))
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 19)
            }
            .padding(.vertical, 4)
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
    var favoriteCount: Int = 0
    var isFavoritesExpanded: Bool = false
    let onSelectDocument: () -> Void
    let onToggleFavorites: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onSelectDocument) {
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
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if favoriteCount > 0 {
                Button(action: onToggleFavorites) {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                        Text("\(favoriteCount)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Image(systemName: isFavoritesExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(.quaternary.opacity(0.6), in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(isFavoritesExpanded ? "Collapse \(favoriteCount) saved favorites." : "Show \(favoriteCount) saved favorites for this book.")
                .accessibilityLabel(isFavoritesExpanded ? "Collapse \(favoriteCount) favorites" : "Expand \(favoriteCount) favorites")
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
