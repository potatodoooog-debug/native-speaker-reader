import NativeSpeakerCore
import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

struct BookshelfView: View {
    @ObservedObject var viewModel: ReaderViewModel
    let onPasteText: () -> Void
    let onImportFile: () -> Void

    @State private var selectedFilter: BookshelfFilterKind = .all
    @State private var searchText = ""
    @State private var isDropTargeted = false
    @State private var renamingDocument: ReadingDocument?
    @State private var pendingDocumentDeletion: ReadingDocument?

    private static let supportedDropExtensions: Set<String> = [
        "pdf", "png", "jpg", "jpeg", "heic", "tiff", "bmp", "txt", "md", "text"
    ]

    private let gridColumns = [
        GridItem(.adaptive(minimum: 196, maximum: 232), spacing: 22, alignment: .top)
    ]

    var body: some View {
        let allSummaries = viewModel.bookshelfSummaries()
        let visibleSummaries = BookshelfQuery.filterAndSort(
            items: allSummaries,
            filter: selectedFilter,
            searchText: searchText,
            sortOrder: viewModel.bookshelfSortOrder
        )

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerRow(totalCount: allSummaries.count)

                if !allSummaries.isEmpty {
                    filterBar(allSummaries: allSummaries)
                } else if viewModel.isImporting {
                    importingStatusPill
                }

                if allSummaries.isEmpty {
                    emptyLibraryView
                } else if visibleSummaries.isEmpty {
                    emptySearchResultView
                } else {
                    switch viewModel.bookshelfDisplayStyle {
                    case .grid:
                        LazyVGrid(columns: gridColumns, spacing: 24) {
                            ForEach(visibleSummaries) { summary in
                                if let document = viewModel.document(withID: summary.id) {
                                    BookshelfGridCard(
                                        summary: summary,
                                        document: document,
                                        isActiveReading: viewModel.selectedDocument?.id == document.id,
                                        viewModel: viewModel,
                                        onOpen: {
                                            viewModel.openDocumentFromBookshelf(document)
                                        },
                                        onOpenFavorites: {
                                            viewModel.openDocumentForFavoritesReview(document)
                                        },
                                        onRename: {
                                            renamingDocument = document
                                        },
                                        onDelete: {
                                            pendingDocumentDeletion = document
                                        }
                                    )
                                }
                            }
                        }
                        .padding(.top, 4)

                    case .list:
                        LazyVStack(spacing: 10) {
                            ForEach(visibleSummaries) { summary in
                                if let document = viewModel.document(withID: summary.id) {
                                    BookshelfListRow(
                                        summary: summary,
                                        document: document,
                                        isActiveReading: viewModel.selectedDocument?.id == document.id,
                                        viewModel: viewModel,
                                        onOpen: {
                                            viewModel.openDocumentFromBookshelf(document)
                                        },
                                        onOpenFavorites: {
                                            viewModel.openDocumentForFavoritesReview(document)
                                        },
                                        onRename: {
                                            renamingDocument = document
                                        },
                                        onDelete: {
                                            pendingDocumentDeletion = document
                                        }
                                    )
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .frame(maxWidth: 1280, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
        .overlay {
            if isDropTargeted {
                dropOverlay
            }
        }
        .sheet(item: $renamingDocument) { document in
            RenameDocumentSheet(
                document: document,
                onSave: { newTitle in
                    viewModel.renameDocument(document, title: newTitle)
                }
            )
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

    private func headerRow(totalCount: Int) -> some View {
        HStack(alignment: .center, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("Bookshelf")
                    .font(.title2.weight(.semibold))
                Text("\(totalCount) \(totalCount == 1 ? "item" : "items")")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Spacer(minLength: 16)

            if totalCount > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Search title or text...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.callout)
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(width: 220)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                }

                Menu {
                    ForEach(BookshelfSortOrder.allCases) { order in
                        Button {
                            viewModel.bookshelfSortOrder = order
                        } label: {
                            Label(
                                order.title,
                                systemImage: viewModel.bookshelfSortOrder == order ? "checkmark" : sortSystemImage(for: order)
                            )
                        }
                    }
                } label: {
                    Label(viewModel.bookshelfSortOrder.title, systemImage: "arrow.up.arrow.down")
                        .font(.callout)
                }
                .menuStyle(.borderedButton)
                .help("Sort books on your Bookshelf.")

                Picker("Display Style", selection: $viewModel.bookshelfDisplayStyle) {
                    ForEach(BookshelfDisplayStyle.allCases) { style in
                        Image(systemName: style == .grid ? "square.grid.2x2" : "list.bullet")
                            .accessibilityLabel(style.title)
                            .tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 76)
                .help("Switch between Grid and List views.")
            }
        }
    }

    private func filterBar(allSummaries: [BookshelfDocumentSummary]) -> some View {
        HStack(spacing: 8) {
            ForEach(BookshelfFilterKind.allCases) { kind in
                let count = allSummaries.filter { kind.matches($0.kind) }.count
                let isSelected = selectedFilter == kind
                Button {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        selectedFilter = kind
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(kind.title)
                        Text("\(count)")
                            .foregroundStyle(isSelected ? Color.teal : .secondary)
                            .monospacedDigit()
                    }
                    .font(.caption.weight(isSelected ? .semibold : .medium))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(
                        isSelected ? Color.teal.opacity(0.14) : Color.primary.opacity(0.05),
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                            .stroke(isSelected ? Color.teal.opacity(0.45) : Color.primary.opacity(0.07), lineWidth: 1)
                    }
                    .foregroundStyle(isSelected ? Color.primary : .secondary)
                }
                .buttonStyle(.plain)
            }

            if viewModel.isImporting {
                importingStatusPill
                    .transition(.opacity)
            }

            Spacer(minLength: 0)
        }
    }

    private var importingStatusPill: some View {
        HStack(spacing: 6) {
            ProgressView()
                .controlSize(.small)
            Text(viewModel.importProgressText ?? "Importing...")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.primary.opacity(0.05), in: Capsule())
    }

    private var emptyLibraryView: some View {
        VStack(spacing: 18) {
            ContentUnavailableView(
                "Your Bookshelf is Empty",
                systemImage: "books.vertical",
                description: Text("Load the sample article, paste text, or import PDFs and screenshots to start reading.")
            )

            HStack(spacing: 10) {
                Button {
                    viewModel.loadDemoArticle()
                } label: {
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

            Text("Or drag and drop PDF, screenshot, or text files anywhere on this shelf.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 56)
        .padding(.horizontal, 24)
        .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.07), lineWidth: 1)
        }
    }

    private var emptySearchResultView: some View {
        VStack(spacing: 14) {
            ContentUnavailableView(
                "No Matching Books",
                systemImage: "magnifyingglass",
                description: Text("Try clearing the search term or switching back to All.")
            )

            Button("Clear Filters") {
                withAnimation(.easeInOut(duration: 0.14)) {
                    selectedFilter = .all
                    searchText = ""
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private var dropOverlay: some View {
        ZStack {
            Rectangle()
                .fill(.regularMaterial)
            VStack(spacing: 12) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.teal)
                Text("Drop to Add to Bookshelf")
                    .font(.headline)
                Text("Supports PDF, PNG/JPG/HEIC screenshots, and TXT/MD files.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                    .foregroundStyle(Color.teal.opacity(0.75))
            )
            .padding(28)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func sortSystemImage(for order: BookshelfSortOrder) -> String {
        switch order {
        case .recentlyRead: "clock"
        case .recentlyAdded: "calendar"
        case .mostFavorited: "star"
        case .title: "textformat"
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        let fileProviders = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        guard !fileProviders.isEmpty else {
            return false
        }

        Task { @MainActor in
            var resolvedURLs: [URL] = []
            for provider in fileProviders {
                if let url = await loadFileURL(from: provider) {
                    resolvedURLs.append(url)
                }
            }
            let validURLs = resolvedURLs.filter {
                Self.supportedDropExtensions.contains($0.pathExtension.lowercased())
            }
            if validURLs.isEmpty {
                viewModel.errorMessage = "No supported files found. Drop PDF, PNG/JPG/HEIC screenshot, or TXT/MD files."
            } else {
                viewModel.importFiles(validURLs, openInReaderWhenFinished: false)
            }
        }
        return true
    }

    private func loadFileURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                let resolved: URL?
                if let url = item as? URL {
                    resolved = url
                } else if let data = item as? Data {
                    resolved = URL(dataRepresentation: data, relativeTo: nil)
                } else if let nsURL = item as? NSURL {
                    resolved = nsURL as URL
                } else {
                    resolved = nil
                }
                continuation.resume(returning: resolved)
            }
        }
    }
}

private struct BookshelfGridCard: View {
    let summary: BookshelfDocumentSummary
    let document: ReadingDocument
    let isActiveReading: Bool
    @ObservedObject var viewModel: ReaderViewModel
    let onOpen: () -> Void
    let onOpenFavorites: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovering = false
    #if os(macOS)
    @State private var thumbnailImage: NSImage?
    #endif

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                Button(action: onOpen) {
                    VStack(alignment: .leading, spacing: 9) {
                        coverContainer
                        Text(summary.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(BookshelfCardButtonStyle())

                Menu {
                    documentMenuItems
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 26, height: 26)
                        .background(.thinMaterial, in: Circle())
                        .overlay {
                            Circle()
                                .stroke(outlineColor, lineWidth: 0.75)
                        }
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .padding(8)
                .opacity(isHovering ? 1 : 0)
                .animation(.easeOut(duration: 0.14), value: isHovering)
                .help("More actions for \(summary.title)")
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(summary.progress.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if summary.favoriteCount > 0 {
                        Button(action: onOpenFavorites) {
                            HStack(spacing: 3) {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                Text("\(summary.favoriteCount)")
                                    .font(.caption2.weight(.semibold))
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .foregroundStyle(.orange)
                            .background(Color.orange.opacity(0.14), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .help("Review \(summary.favoriteCount) saved \(summary.favoriteCount == 1 ? "favorite" : "favorites") in Reader.")
                    } else {
                        Text("\(summary.wordCount) words")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                }

                if let fraction = summary.progress.fraction {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(isActiveReading ? Color.teal : Color.accentColor.opacity(0.75))
                                .frame(width: max(4, geo.size.width * fraction))
                        }
                    }
                    .frame(height: 2.5)
                }
            }
        }
        .onHover { hovering in
            isHovering = hovering
        }
        .contextMenu {
            documentMenuItems
        }
        .task(id: document.id) {
            await loadCoverIfNeeded()
        }
    }

    @ViewBuilder
    private var coverContainer: some View {
        ZStack {
            coverArtwork

            VStack {
                HStack {
                    kindBadge
                    Spacer()
                }
                Spacer()
                if isActiveReading {
                    HStack {
                        readingBadge
                        Spacer()
                    }
                }
            }
            .padding(8)
        }
        .aspectRatio(0.75, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            if isActiveReading {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.teal.opacity(0.85), lineWidth: 1.5)
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(outlineColor, lineWidth: 1)
            }
        }
        .shadow(
            color: Color.black.opacity(colorScheme == .dark ? (isHovering ? 0.38 : 0.30) : (isHovering ? 0.13 : 0.08)),
            radius: isHovering ? 12 : 8,
            x: 0,
            y: isHovering ? 5 : 3
        )
        .shadow(
            color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.05),
            radius: 2,
            x: 0,
            y: 1
        )
        .scaleEffect(isHovering ? 1.015 : 1.0)
        .animation(.spring(response: 0.24, dampingFraction: 1.0), value: isHovering)
    }

    @ViewBuilder
    private var coverArtwork: some View {
        switch summary.kind {
        case .pdf:
            #if os(macOS)
            if let thumbnailImage {
                Color.white
                    .overlay {
                        GeometryReader { geo in
                            Image(nsImage: thumbnailImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                        }
                    }
            } else {
                paperFallbackCover(systemImage: "doc.richtext")
            }
            #else
            paperFallbackCover(systemImage: "doc.richtext")
            #endif

        case .image:
            #if os(macOS)
            if let thumbnailImage {
                neutralImageBacking
                    .overlay {
                        GeometryReader { geo in
                            Image(nsImage: thumbnailImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                        }
                    }
            } else {
                paperFallbackCover(systemImage: "photo")
            }
            #else
            paperFallbackCover(systemImage: "photo")
            #endif

        case .text:
            editorialTextCover
        }
    }

    private var editorialTextCover: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle()
                .fill(Color.teal.opacity(0.45))
                .frame(height: 2)

            Spacer(minLength: 8)

            Text(summary.title)
                .font(.system(.callout, design: .serif).weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            Rectangle()
                .fill(Color.primary.opacity(0.10))
                .frame(height: 1)

            Text(summary.excerpt.isEmpty ? "Plain text document" : summary.excerpt)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(4)
                .lineSpacing(2)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 4)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .padding(.top, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(editorialPaperColor)
    }

    private func paperFallbackCover(systemImage: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 26, weight: .regular))
                .foregroundStyle(.secondary)
            Text(summary.title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(neutralImageBacking)
    }

    private var kindBadge: some View {
        Text(kindShortLabel)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.thinMaterial, in: Capsule())
    }

    private var readingBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.teal)
                .frame(width: 6, height: 6)
            Text("Reading")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(.thinMaterial, in: Capsule())
    }

    @ViewBuilder
    private var documentMenuItems: some View {
        Button {
            onOpen()
        } label: {
            Label("Open in Reader", systemImage: "book.pages")
        }

        if summary.favoriteCount > 0 {
            Button {
                onOpenFavorites()
            } label: {
                Label("Review Favorites (\(summary.favoriteCount))", systemImage: "star.fill")
            }
        }

        Button {
            onRename()
        } label: {
            Label("Rename...", systemImage: "pencil")
        }

        Divider()

        Button(role: .destructive) {
            onDelete()
        } label: {
            Label("Delete Document", systemImage: "trash")
        }
    }

    private var kindShortLabel: String {
        switch summary.kind {
        case .pdf: "PDF"
        case .image: "IMG"
        case .text: "TXT"
        }
    }

    private var outlineColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    private var editorialPaperColor: Color {
        colorScheme == .dark
            ? Color(red: 0.145, green: 0.145, blue: 0.140)
            : Color(red: 0.978, green: 0.972, blue: 0.955)
    }

    private var neutralImageBacking: Color {
        colorScheme == .dark
            ? Color(red: 0.14, green: 0.14, blue: 0.15)
            : Color(red: 0.95, green: 0.95, blue: 0.96)
    }

    private func loadCoverIfNeeded() async {
        #if os(macOS)
        guard summary.kind != .text else { return }
        if let cached = viewModel.coverThumbnailService.cachedImage(for: document.id) {
            thumbnailImage = cached
        }
        let result = await viewModel.coverThumbnailService.loadThumbnail(
            for: document,
            sourceURL: viewModel.fileURL(for: document),
            knownPDFPageCount: viewModel.pdfPageCount(for: document.id)
        )
        if let image = result.image {
            thumbnailImage = image
        }
        if let pageCount = result.pdfPageCount {
            viewModel.updatePDFPageCount(pageCount, for: document.id)
        }
        #endif
    }
}

private struct BookshelfListRow: View {
    let summary: BookshelfDocumentSummary
    let document: ReadingDocument
    let isActiveReading: Bool
    @ObservedObject var viewModel: ReaderViewModel
    let onOpen: () -> Void
    let onOpenFavorites: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    #if os(macOS)
    @State private var thumbnailImage: NSImage?
    #endif

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    miniCover
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(summary.title)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)

                            if isActiveReading {
                                Text("Reading")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.teal)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Color.teal.opacity(0.14), in: Capsule())
                            }
                        }

                        if !summary.excerpt.isEmpty {
                            Text(summary.excerpt.replacingOccurrences(of: "\n", with: " "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 12)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 14) {
                Text(summary.kind.displayName)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.primary.opacity(0.05), in: Capsule())

                Text(summary.progress.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(minWidth: 88, alignment: .trailing)

                Text("\(summary.wordCount) words")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
                    .frame(minWidth: 74, alignment: .trailing)

                if summary.favoriteCount > 0 {
                    Button(action: onOpenFavorites) {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                            Text("\(summary.favoriteCount)")
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .foregroundStyle(.orange)
                        .background(Color.orange.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Review \(summary.favoriteCount) saved \(summary.favoriteCount == 1 ? "favorite" : "favorites") in Reader.")
                }

                Menu {
                    Button {
                        onOpen()
                    } label: {
                        Label("Open in Reader", systemImage: "book.pages")
                    }
                    if summary.favoriteCount > 0 {
                        Button {
                            onOpenFavorites()
                        } label: {
                            Label("Review Favorites (\(summary.favoriteCount))", systemImage: "star.fill")
                        }
                    }
                    Button {
                        onRename()
                    } label: {
                        Label("Rename...", systemImage: "pencil")
                    }
                    Divider()
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Label("Delete Document", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            isActiveReading ? Color.teal.opacity(0.06) : Color.primary.opacity(0.03),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(
                    isActiveReading ? Color.teal.opacity(0.65) : outlineColor,
                    lineWidth: isActiveReading ? 1.5 : 1
                )
        }
        .contextMenu {
            Button {
                onOpen()
            } label: {
                Label("Open in Reader", systemImage: "book.pages")
            }
            if summary.favoriteCount > 0 {
                Button {
                    onOpenFavorites()
                } label: {
                    Label("Review Favorites (\(summary.favoriteCount))", systemImage: "star.fill")
                }
            }
            Button {
                onRename()
            } label: {
                Label("Rename...", systemImage: "pencil")
            }
            Divider()
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete Document", systemImage: "trash")
            }
        }
        .task(id: document.id) {
            await loadCoverIfNeeded()
        }
    }

    @ViewBuilder
    private var miniCover: some View {
        Group {
            switch summary.kind {
            case .pdf, .image:
                #if os(macOS)
                if let thumbnailImage {
                    Color.white
                        .overlay {
                            GeometryReader { geo in
                                Image(nsImage: thumbnailImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                            }
                        }
                } else {
                    miniFallback(systemImage: summary.kind == .pdf ? "doc.richtext" : "photo")
                }
                #else
                miniFallback(systemImage: summary.kind == .pdf ? "doc.richtext" : "photo")
                #endif
            case .text:
                miniFallback(systemImage: "doc.text")
            }
        }
        .frame(width: 42, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(outlineColor, lineWidth: 1)
        }
    }

    private func miniFallback(systemImage: String) -> some View {
        ZStack {
            (colorScheme == .dark ? Color(red: 0.145, green: 0.145, blue: 0.140) : Color(red: 0.978, green: 0.972, blue: 0.955))
            Image(systemName: systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var outlineColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    private func loadCoverIfNeeded() async {
        #if os(macOS)
        guard summary.kind != .text else { return }
        if let cached = viewModel.coverThumbnailService.cachedImage(for: document.id) {
            thumbnailImage = cached
        }
        let result = await viewModel.coverThumbnailService.loadThumbnail(
            for: document,
            sourceURL: viewModel.fileURL(for: document),
            knownPDFPageCount: viewModel.pdfPageCount(for: document.id)
        )
        if let image = result.image {
            thumbnailImage = image
        }
        if let pageCount = result.pdfPageCount {
            viewModel.updatePDFPageCount(pageCount, for: document.id)
        }
        #endif
    }
}

private struct BookshelfCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct RenameDocumentSheet: View {
    let document: ReadingDocument
    let onSave: (String) -> String?

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTitleFocused: Bool
    @State private var titleDraft: String
    @State private var validationError: String?

    init(document: ReadingDocument, onSave: @escaping (String) -> String?) {
        self.document = document
        self.onSave = onSave
        _titleDraft = State(initialValue: document.title)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Rename Document")
                .font(.headline)

            TextField("Document title", text: $titleDraft)
                .textFieldStyle(.roundedBorder)
                .focused($isTitleFocused)
                .onChange(of: titleDraft) { _, _ in
                    validationError = nil
                }
                .onSubmit {
                    attemptSave()
                }

            if let validationError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(validationError)
                        .font(.caption)
                        .foregroundStyle(.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    attemptSave()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 400)
        .onAppear {
            isTitleFocused = true
        }
    }

    private func attemptSave() {
        if let error = onSave(titleDraft) {
            validationError = error
        } else {
            dismiss()
        }
    }
}
