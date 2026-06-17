import NativeSpeakerCore
import SwiftUI

struct ExplanationPanel: View {
    @ObservedObject var viewModel: ReaderViewModel
    var onOpenSettings: () -> Void = {}
    @State private var historyFilter: HistoryFilter = .all
    @State private var showCurrentDocumentOnly = false
    @State private var historyPage = 1
    @State private var pendingHistoryDeletion: LookupHistoryItem?

    private let panelContentMaxWidth: CGFloat = 940
    private let historyPageSize = 10

    var body: some View {
        panelContent
            .onChange(of: viewModel.latestSavedLookup?.id) { _, newValue in
                if newValue != nil {
                    viewModel.showCurrentExplanation()
                }
            }
            .onChange(of: viewModel.historyDetailItemID) { _, newValue in
                guard let newValue else {
                    return
                }
                if viewModel.historyDetailPrefersFavoritesFilter {
                    historyFilter = .favorites
                }
                revealHistoryItem(newValue)
            }
            .onChange(of: historyFilter) { _, _ in
                revealActiveHistoryItemOrResetPage()
            }
            .onChange(of: showCurrentDocumentOnly) { _, _ in
                revealActiveHistoryItemOrResetPage()
            }
            .onChange(of: filteredHistory.count) { _, _ in
                clampHistoryPage()
            }
            .confirmationDialog(
                "Delete this history item?",
                isPresented: isShowingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete History Item", role: .destructive) {
                    if let item = pendingHistoryDeletion {
                        deleteHistoryItem(item)
                    }
                    pendingHistoryDeletion = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingHistoryDeletion = nil
                }
            } message: {
                Text(deleteConfirmationMessage)
            }
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    currentWorkflowView
                    detailView
                    historyView
                }
                .frame(maxWidth: panelContentMaxWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding()
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Label("Explain", systemImage: "sparkles")
                .font(.headline)
            Spacer()
            aiPathPill
            if viewModel.isExplaining {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding()
    }

    private var aiPathPill: some View {
        HStack(spacing: 6) {
            Image(systemName: viewModel.aiServiceStatus.allowsLiveRequests ? "bolt.horizontal.circle.fill" : "sparkles")
                .foregroundStyle(viewModel.aiServiceStatus.allowsLiveRequests ? .green : .secondary)
            Text(viewModel.aiPathSummary)
                .lineLimit(1)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .help(viewModel.aiPathDetail)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(0.65), in: Capsule())
    }

    private var aiStatusView: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: viewModel.aiServiceStatus.systemImage)
                .foregroundStyle(viewModel.aiServiceStatus.allowsLiveRequests ? .green : .secondary)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                Text(viewModel.aiServiceStatus.title)
                    .font(.headline)
                Text(viewModel.aiServiceStatus.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary)
        }
    }

    @ViewBuilder
    private var aiStatusCard: some View {
        if shouldShowAIStatusCard {
            aiStatusView
        }
    }

    private var shouldShowAIStatusCard: Bool {
        viewModel.aiServiceStatus.mode != .live
    }

    @ViewBuilder
    private var liveRequirementGuidance: some View {
        if viewModel.aiServiceStatus.mode == .missingKey {
            VStack(alignment: .leading, spacing: 10) {
                Label("Live provider needed for this reading", systemImage: "lock.open")
                    .font(.headline)
                Text("Demo articles can use Preview so you can try the app. For your own imported text, screenshots, and PDFs, the app uses your selected provider to keep explanations honest and tied to the real content.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Open Settings, choose a provider, save the API key in Keychain, then run Check Connection.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    onOpenSettings()
                } label: {
                    Label("Open Settings", systemImage: "gearshape")
                }
                .buttonStyle(.bordered)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.blue.opacity(0.32))
            }
        }
    }

    private var selectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if hasSelection {
                HStack(spacing: 8) {
                    Label(selectionReadyTitle, systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.green)
                    Text(selectionSourceSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                Text(viewModel.selectedText)
                    .font(.body)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !viewModel.surroundingContext.isEmpty {
                    Text("Context ready · \(TextMetrics.analyze(viewModel.surroundingContext).formattedSummary)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Label("No Selection", systemImage: "cursorarrow.click")
                    .font(.headline)
                Text(emptySelectionGuidance)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary)
        }
    }

    private var explainButton: some View {
        Button {
            if needsLiveProviderSetup {
                onOpenSettings()
            } else {
                viewModel.explainSelection()
            }
        } label: {
            HStack {
                if viewModel.isExplaining {
                    ProgressView()
                        .controlSize(.small)
                }
                Label(explainButtonTitle, systemImage: needsLiveProviderSetup ? "gearshape" : "text.magnifyingglass")
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .disabled((!needsLiveProviderSetup && !hasSelection) || viewModel.isExplaining)
    }

    private var needsLiveProviderSetup: Bool {
        viewModel.aiServiceStatus.mode == .missingKey
    }

    private var explainButtonTitle: String {
        if viewModel.isExplaining {
            return "Explaining..."
        }
        if needsLiveProviderSetup {
            return "Open Settings to Explain"
        }
        return "Explain Selection"
    }

    private var selectionReadyTitle: String {
        if viewModel.selectedDocument?.kind == .pdf {
            return "PDF Selection Ready"
        }
        return "Selection Ready"
    }

    private var selectionSourceSummary: String {
        guard let document = viewModel.selectedDocument else {
            return "Ready to explain"
        }
        return "\(document.kind.displayName) · ready to explain"
    }

    private var emptySelectionGuidance: String {
        if viewModel.selectedDocument?.kind == .pdf {
            return "Drag across English text in the PDF page, then explain the selection."
        }
        return "Select text in the reader to prepare an explanation."
    }

    @ViewBuilder
    private var currentWorkflowView: some View {
        if !isViewingHistoryDetail {
            aiStatusCard
            liveRequirementGuidance
            selectionCard
            explainButton
            inlineError
        }
    }

    @ViewBuilder
    private var inlineError: some View {
        if let failure = viewModel.explanationFailure {
            VStack(alignment: .leading, spacing: 10) {
                Label(failure.title, systemImage: "exclamationmark.triangle")
                    .font(.headline)
                Text(failure.message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                if let diagnostic = failure.diagnostic {
                    DiagnosticSuggestionList(diagnostic: diagnostic)
                }
                if failure.kind != .selectionTooLarge {
                    Button {
                        viewModel.retryExplanation()
                    } label: {
                        Label("Retry", systemImage: "arrow.clockwise")
                    }
                    .disabled(!hasSelection || viewModel.isExplaining)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.orange.opacity(0.45))
            }
        }
    }

    @ViewBuilder
    private var savedLookupNotice: some View {
        if let latestSavedLookup = viewModel.latestSavedLookup {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: latestSavedLookup.isFavorite ? "star.fill" : "checkmark.circle.fill")
                    .foregroundStyle(latestSavedLookup.isFavorite ? .yellow : .green)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Saved to History")
                        .font(.headline)
                    Text("\(latestSavedLookup.createdAt.formatted(date: .abbreviated, time: .shortened)) · Current explanation shown below and saved in History.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.green.opacity(0.35))
            }
        }
    }

    private var waitingState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ready")
                .font(.headline)
            Text("Explanation results will appear here after a selection is sent.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var detailView: some View {
        if let selectedHistoryItem {
            HistoryDetailView(
                item: selectedHistoryItem,
                sourceSummary: viewModel.sourceSummary(for: selectedHistoryItem),
                isSourceMissing: selectedHistoryItem.documentID != nil && viewModel.sourceDocument(for: selectedHistoryItem) == nil,
                onBack: {
                    viewModel.showCurrentExplanation()
                }
            ) {
                viewModel.toggleFavorite(selectedHistoryItem)
            }
        } else if let explanation = viewModel.explanation {
            savedLookupNotice
            ExplanationResultView(result: explanation)
        } else if !hasSelection {
            waitingState
        }
    }

    private var historyView: some View {
        VStack(alignment: .leading, spacing: 12) {
            historyHeader
            historyControls
            if filteredHistory.isEmpty {
                ContentUnavailableView(
                    "No Matching History",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Saved explanations will appear here.")
                )
                .frame(maxWidth: .infinity)
            } else {
                ForEach(pagedHistory) { item in
                    HistoryRow(
                        item: item,
                        isSelected: activeHistoryItemID == item.id,
                        onSelect: {
                            viewModel.openHistoryItem(item)
                        },
                        onFavorite: {
                            viewModel.toggleFavorite(item)
                        },
                        onDelete: {
                            pendingHistoryDeletion = item
                        }
                    )
                }
                historyPagination
            }
        }
    }

    private var historyHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("History")
                    .font(.headline)
                Text(historyScopeSummary)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(filteredHistory.count)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var historyControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("History Filter", selection: $historyFilter) {
                ForEach(HistoryFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }
            .pickerStyle(.segmented)

            if viewModel.selectedDocument != nil {
                documentScopeToggle
            }
        }
    }

    private var documentScopeToggle: some View {
        Toggle(isOn: $showCurrentDocumentOnly) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Current Document")
                        .font(.caption)
                        .fontWeight(.medium)
                    Text(documentScopeCountText)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Text(documentScopeDetailText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .toggleStyle(.switch)
        .help("Show only saved explanations from the current document.")
    }

    @ViewBuilder
    private var historyPagination: some View {
        if historyPageCount > 1 {
            HStack(spacing: 10) {
                Button {
                    historyPage = max(1, historyPage - 1)
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                        .labelStyle(.iconOnly)
                }
                .disabled(historyPage <= 1)
                .help("Previous history page")

                Menu {
                    ForEach(1...historyPageCount, id: \.self) { page in
                        Button {
                            historyPage = page
                        } label: {
                            if page == historyPage {
                                Label("Page \(page)", systemImage: "checkmark")
                            } else {
                                Text("Page \(page)")
                            }
                        }
                    }
                } label: {
                    Label("Page \(historyPage) / \(historyPageCount)", systemImage: "number")
                        .labelStyle(.titleAndIcon)
                }
                .menuStyle(.button)
                .help("Jump to history page")

                Button {
                    historyPage = min(historyPageCount, historyPage + 1)
                } label: {
                    Label("Next", systemImage: "chevron.right")
                        .labelStyle(.iconOnly)
                }
                .disabled(historyPage >= historyPageCount)
                .help("Next history page")

                Spacer()

                Text("\(filteredHistory.count) total")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private var filteredHistory: [LookupHistoryItem] {
        historyMatchingFilter.filter { item in
            !showCurrentDocumentOnly || item.documentID == viewModel.selectedDocument?.id
        }
    }

    private var historyMatchingFilter: [LookupHistoryItem] {
        viewModel.repository.history.filter { item in
            historyFilter == .all || item.isFavorite
        }
    }

    private var currentDocumentHistoryCount: Int {
        guard let documentID = viewModel.selectedDocument?.id else {
            return 0
        }
        return historyMatchingFilter.filter { $0.documentID == documentID }.count
    }

    private var documentScopeCountText: String {
        "\(currentDocumentHistoryCount) here · \(historyMatchingFilter.count) available"
    }

    private var documentScopeDetailText: String {
        if showCurrentDocumentOnly {
            return "Showing saved explanations from this reader document."
        }
        return "All documents visible."
    }

    private var historyScopeSummary: String {
        if showCurrentDocumentOnly {
            return "Current document only."
        }
        if historyFilter == .favorites {
            return "Favorites across documents."
        }
        return "All saved explanations."
    }

    private var pagedHistory: [LookupHistoryItem] {
        let start = (historyPage - 1) * historyPageSize
        guard filteredHistory.indices.contains(start) else {
            return []
        }
        return Array(filteredHistory.dropFirst(start).prefix(historyPageSize))
    }

    private var historyPageCount: Int {
        guard !filteredHistory.isEmpty else {
            return 1
        }
        return ((filteredHistory.count - 1) / historyPageSize) + 1
    }

    private var selectedHistoryItem: LookupHistoryItem? {
        guard let historyDetailItemID = viewModel.historyDetailItemID else {
            return nil
        }
        return viewModel.repository.history.first { $0.id == historyDetailItemID }
    }

    private var isViewingHistoryDetail: Bool {
        selectedHistoryItem != nil
    }

    private var activeHistoryItemID: UUID? {
        viewModel.historyDetailItemID ?? viewModel.latestSavedLookup?.id
    }

    private var hasSelection: Bool {
        !viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isShowingDeleteConfirmation: Binding<Bool> {
        Binding {
            pendingHistoryDeletion != nil
        } set: { isPresented in
            if !isPresented {
                pendingHistoryDeletion = nil
            }
        }
    }

    private var deleteConfirmationMessage: String {
        guard let pendingHistoryDeletion else {
            return "This removes the saved explanation from local history."
        }

        let preview = pendingHistoryDeletion.selectedText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .historyDeletionPreview
        guard !preview.isEmpty else {
            return "This removes the saved explanation from local history."
        }

        return "This removes the saved explanation for \"\(preview)\" from local history."
    }

    private func resetHistoryPage() {
        historyPage = 1
    }

    private func clampHistoryPage() {
        historyPage = min(max(1, historyPage), historyPageCount)
    }

    private func revealActiveHistoryItemOrResetPage() {
        if let activeHistoryItemID,
           filteredHistory.contains(where: { $0.id == activeHistoryItemID }) {
            revealHistoryItem(activeHistoryItemID)
        } else {
            resetHistoryPage()
        }
    }

    private func revealHistoryItem(_ itemID: UUID) {
        guard let index = filteredHistory.firstIndex(where: { $0.id == itemID }) else {
            return
        }
        historyPage = (index / historyPageSize) + 1
    }

    private func deleteHistoryItem(_ item: LookupHistoryItem) {
        viewModel.deleteHistoryItem(item)
        clampHistoryPage()
    }
}

private extension String {
    var historyDeletionPreview: String {
        let maxLength = 88
        guard count > maxLength else {
            return self
        }

        let endIndex = index(startIndex, offsetBy: maxLength)
        return "\(self[..<endIndex])..."
    }
}

private enum HistoryFilter: String, CaseIterable, Identifiable {
    case all
    case favorites

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .all:
            "All"
        case .favorites:
            "Favorites"
        }
    }
}

private struct ExplanationResultView: View {
    let result: ExplanationResult

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExplanationSection(title: "中文精讲", text: result.chineseExplanation)
            ExplanationSection(title: "语法解析", text: result.grammarAnalysis)
            ExplanationSection(title: "场景与语气", text: result.usageScenarios.joined(separator: "\n"))
            ExplanationSection(title: "可复用表达", text: result.keyPhrases.joined(separator: "\n"))
            ExplanationSection(title: "自然表达提示", text: result.naturalExpressionNotes)
        }
    }
}

private struct ExplanationSection: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(text.isEmpty ? "No details returned." : text)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct HistoryDetailView: View {
    let item: LookupHistoryItem
    let sourceSummary: String
    let isSourceMissing: Bool
    let onBack: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            Divider()

            HistorySelectedQuote(text: item.selectedText)
            HistoryDetailExplanationSection(title: "中文精讲", text: item.explanationSummary)
            HistoryDetailExplanationSection(title: "语法解析", text: item.grammarNotes)
            HistoryDetailExplanationSection(title: "场景与语气", text: item.usageScenarios, style: .list)
            HistoryDetailExplanationSection(title: "可复用表达", text: item.keyPhrases, style: .phraseList)
            HistoryDetailExplanationSection(title: "自然表达提示", text: item.naturalExpressionNotes)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("History Detail")
                    .font(.headline)
                Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Label(sourceSummary, systemImage: isSourceMissing ? "exclamationmark.triangle" : "doc.text")
                    .font(.caption)
                    .foregroundStyle(isSourceMissing ? .orange : .secondary)
                    .lineLimit(2)
            }
            HistoryHeaderActionsLayout(spacing: 8) {
                backButton
                favoriteButton
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var backButton: some View {
        Button(action: onBack) {
            Label("Back to Current", systemImage: "arrow.uturn.backward")
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.bordered)
        .fixedSize(horizontal: true, vertical: false)
        .help("Return to the current explanation.")
    }

    private var favoriteButton: some View {
        Button(action: onFavorite) {
            Label(item.isFavorite ? "Favorited" : "Favorite", systemImage: item.isFavorite ? "star.fill" : "star")
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.bordered)
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct HistorySelectedQuote: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Selected")
                .font(.headline)
            HStack(alignment: .top, spacing: 12) {
                Rectangle()
                    .fill(Color.accentColor.opacity(0.55))
                    .frame(width: 2)
                    .clipShape(Capsule())
                Text(displayText)
                    .font(.body)
                    .lineSpacing(3)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
        }
    }

    private var displayText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "No selected text saved." : trimmed
    }
}

private enum HistoryDetailExplanationSectionStyle {
    case paragraph
    case list
    case phraseList
}

private struct HistoryDetailExplanationSection: View {
    let title: String
    let text: String
    var style: HistoryDetailExplanationSectionStyle = .paragraph

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.primary)
            content
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var content: some View {
        switch style {
        case .paragraph:
            Text(displayText)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(4)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .list:
            bulletList
        case .phraseList:
            phraseList
        }
    }

    private var bulletList: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(displayLines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(Color.secondary.opacity(0.5))
                        .frame(width: 4, height: 4)
                        .padding(.top, 8)
                    Text(line)
                        .font(.body)
                        .lineSpacing(3)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var phraseList: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(displayLines.enumerated()), id: \.offset) { _, phrase in
                Text(phrase)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .padding(.vertical, 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var displayText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "No details returned." : trimmed
    }

    private var displayLines: [String] {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return lines.isEmpty ? ["No details returned."] : lines
    }
}

private struct HistoryHeaderActionsLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        guard !sizes.isEmpty else {
            return .zero
        }

        let availableWidth = proposal.width
        if usesHorizontalLayout(availableWidth: availableWidth, sizes: sizes) {
            let width = availableWidth ?? horizontalWidth(for: sizes)
            return CGSize(width: width, height: horizontalHeight(for: sizes))
        }

        let width = availableWidth ?? verticalWidth(for: sizes)
        return CGSize(width: width, height: verticalHeight(for: sizes))
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        guard !sizes.isEmpty else {
            return
        }

        if usesHorizontalLayout(availableWidth: bounds.width, sizes: sizes) {
            var x = bounds.minX
            for (index, subview) in subviews.enumerated() {
                let size = sizes[index]
                let y = bounds.minY + (bounds.height - size.height) / 2
                subview.place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(size)
                )
                x += size.width + spacing
            }
            return
        }

        var y = bounds.minY
        for (index, subview) in subviews.enumerated() {
            let size = sizes[index]
            subview.place(
                at: CGPoint(x: bounds.minX, y: y),
                anchor: .topLeading,
                proposal: ProposedViewSize(size)
            )
            y += size.height + spacing
        }
    }

    private func usesHorizontalLayout(availableWidth: CGFloat?, sizes: [CGSize]) -> Bool {
        guard let availableWidth else {
            return true
        }
        return horizontalWidth(for: sizes) <= availableWidth
    }

    private func horizontalWidth(for sizes: [CGSize]) -> CGFloat {
        sizes.reduce(0) { $0 + $1.width } + totalSpacing(for: sizes.count)
    }

    private func horizontalHeight(for sizes: [CGSize]) -> CGFloat {
        sizes.map(\.height).max() ?? 0
    }

    private func verticalWidth(for sizes: [CGSize]) -> CGFloat {
        sizes.map(\.width).max() ?? 0
    }

    private func verticalHeight(for sizes: [CGSize]) -> CGFloat {
        sizes.reduce(0) { $0 + $1.height } + totalSpacing(for: sizes.count)
    }

    private func totalSpacing(for count: Int) -> CGFloat {
        CGFloat(max(count - 1, 0)) * spacing
    }
}

private struct HistoryRow: View {
    let item: LookupHistoryItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onFavorite: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            rowHeader
            Text(item.explanationSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSelected ? Color.accentColor.opacity(0.09) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.accentColor.opacity(0.6) : Color.secondary.opacity(0.12))
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }

    private var rowHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.selectedText)
                    .font(.callout)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .lineLimit(3)
                metadataLine
            }
            Spacer()
            rowActions
        }
    }

    private var metadataLine: some View {
        HStack(spacing: 6) {
            Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
            if item.isFavorite {
                HistoryStatusBadge(title: "Favorite", systemImage: "star.fill", tint: .yellow)
            }
            if isSelected {
                HistoryStatusBadge(title: "Viewing", systemImage: "eye", tint: Color.accentColor)
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    private var rowActions: some View {
        HStack(spacing: 8) {
            Button(action: onFavorite) {
                Image(systemName: item.isFavorite ? "star.fill" : "star")
            }
            .buttonStyle(.plain)
            .help(item.isFavorite ? "Remove favorite" : "Mark as favorite")

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Delete history item")
        }
    }
}

private struct HistoryStatusBadge: View {
    let title: String
    let systemImage: String
    let tint: Color

    var body: some View {
        Label(title, systemImage: systemImage)
            .labelStyle(.titleAndIcon)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundStyle(tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(tint.opacity(0.12), in: Capsule())
    }
}
