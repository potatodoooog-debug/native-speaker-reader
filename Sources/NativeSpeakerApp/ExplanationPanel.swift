import NativeSpeakerCore
import SwiftUI

private enum ExplanationPanelTab: String, CaseIterable, Identifiable {
    case explain
    case history

    var id: String { rawValue }
    var title: String {
        switch self {
        case .explain: "Explain"
        case .history: "History"
        }
    }
}

struct ExplanationPanel: View {
    @ObservedObject var viewModel: ReaderViewModel
    var onOpenSettings: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeTab: ExplanationPanelTab = .explain
    @State private var historyFilter: HistoryFilterScope = .all
    @State private var showCurrentDocumentOnly = false
    @State private var searchQuery = ""
    @State private var historyPage = 1
    @State private var pendingHistoryDeletion: LookupHistoryItem?
    @State private var lastObservedFollowUpNoteID: UUID?

    private let noteMaxWidth: CGFloat = 760
    private let historyPageSize = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            panelHeader
            Divider()

            switch activeTab {
            case .explain:
                explainTabContent
            case .history:
                historyTabContent
            }
        }
        .onChange(of: viewModel.isExplaining) { _, isExplaining in
            if isExplaining {
                activeTab = .explain
            }
        }
        .onChange(of: viewModel.latestSavedLookup?.id) { _, newValue in
            if newValue != nil {
                activeTab = .explain
                viewModel.showCurrentExplanation()
            }
        }
        .onChange(of: viewModel.historyDetailItemID) { _, newValue in
            guard let newValue else {
                return
            }
            syncForOpenedHistoryItem(newValue)
        }
        .onChange(of: viewModel.historyDetailOpenToken) { _, _ in
            guard let itemID = viewModel.historyDetailItemID else {
                return
            }
            syncForOpenedHistoryItem(itemID)
        }
        .onChange(of: historyFilter) { _, _ in
            revealActiveHistoryItemOrResetPage()
        }
        .onChange(of: showCurrentDocumentOnly) { _, _ in
            revealActiveHistoryItemOrResetPage()
        }
        .onChange(of: searchQuery) { _, _ in
            resetHistoryPage()
        }
        .onChange(of: viewModel.selectedDocument?.id) { _, newDocID in
            if newDocID == nil {
                showCurrentDocumentOnly = false
            }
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

    private var panelHeader: some View {
        HStack(spacing: 10) {
            Picker("Workspace", selection: $activeTab) {
                ForEach(ExplanationPanelTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .fixedSize()

            Spacer(minLength: 8)

            if viewModel.isExplaining && activeTab == .history {
                ProgressView()
                    .controlSize(.small)
            }

            aiPathPill
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 54)
    }

    private var aiPathPill: some View {
        HStack(spacing: 5) {
            Image(systemName: viewModel.isKeychainAccessDenied ? "lock.shield.fill" : (viewModel.aiServiceStatus.allowsLiveRequests ? "bolt.horizontal.circle.fill" : "sparkles"))
                .font(.caption2)
                .foregroundStyle(viewModel.isKeychainAccessDenied ? .orange : (viewModel.aiServiceStatus.allowsLiveRequests ? .green : .secondary))
            Text(viewModel.aiPathSummary)
                .lineLimit(1)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .help(viewModel.aiPathDetail)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.05), in: Capsule())
    }

    // MARK: - Explain Tab

    private var explainTabContent: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if viewModel.isKeychainAccessDenied, !isViewingHistoryDetail {
                        KeychainLockedBanner(
                            actionTitle: hasSelection ? "重新授权并精讲" : "重新授权解锁",
                            isAuthorizing: viewModel.isAuthorizingKeychain
                        ) {
                            viewModel.authorizeKeychainAccess(resumePendingExplain: hasSelection)
                        }
                        .transition(reduceMotion ? .identity : .opacity)
                    }

                    if viewModel.aiServiceStatus.mode == .missingKey, !isViewingHistoryDetail {
                        liveRequirementBanner
                    } else if viewModel.aiServiceStatus.usesPreviewExplanations,
                              !isViewingHistoryDetail,
                              viewModel.explanation == nil,
                              !viewModel.isExplaining {
                        previewModeNotice
                    }

                    if let failure = viewModel.explanationFailure,
                       !isViewingHistoryDetail,
                       !(failure.kind == .keychainLocked && viewModel.isKeychainAccessDenied) {
                        inlineFailureBanner(failure)
                    }

                    if viewModel.isExplaining {
                        explainingSkeletonState
                    } else if let historyItem = selectedHistoryItem {
                        ExplanationNoteView(
                            selectedText: historyItem.selectedText,
                            chineseExplanation: historyItem.explanationSummary,
                            grammarAnalysis: historyItem.grammarNotes,
                            usageScenarioLines: splitLines(historyItem.usageScenarios),
                            keyPhraseLines: splitLines(historyItem.keyPhrases),
                            naturalExpressionNotes: historyItem.naturalExpressionNotes,
                            noteSpeechID: "note-\(historyItem.id.uuidString)",
                            historyItem: historyItem,
                            historySourceSummary: viewModel.sourceSummary(for: historyItem),
                            isSourceMissing: historyItem.documentID != nil && viewModel.sourceDocument(for: historyItem) == nil,
                            isViewingHistoryDetail: true,
                            speechService: viewModel.speechService,
                            askingFollowUpItemID: viewModel.askingFollowUpItemID,
                            followUpErrorMessage: viewModel.followUpErrorMessage,
                            followUpErrorNeedsSettings: viewModel.followUpErrorNeedsSettings,
                            onBackToCurrent: {
                                viewModel.showCurrentExplanation()
                            },
                            onToggleFavorite: {
                                viewModel.toggleFavorite(historyItem)
                            },
                            onSpeak: { text, id in
                                viewModel.toggleSpeak(text: text, id: id)
                            },
                            onCopyNote: {
                                AppClipboard.copy(HistoryClipboardFormatter.format(item: historyItem))
                            },
                            onCopyPhrase: { phrase in
                                AppClipboard.copy(phrase)
                            },
                            onAskFollowUp: { question, item in
                                viewModel.askFollowUp(question: question, for: item)
                            },
                            onDeleteFollowUp: { turn, item in
                                viewModel.deleteFollowUp(turn, from: item)
                            },
                            onDismissFollowUpError: {
                                viewModel.clearFollowUpError()
                            },
                            onOpenSettings: onOpenSettings,
                            onRevealFollowUpBottom: {
                                scrollToFollowUpBottom(scrollProxy)
                            }
                        )
                    } else if let result = viewModel.explanation {
                        let liveSavedItem = liveLatestSavedLookup
                        ExplanationNoteView(
                            selectedText: viewModel.selectedText,
                            chineseExplanation: result.chineseExplanation,
                            grammarAnalysis: result.grammarAnalysis,
                            usageScenarioLines: cleanedLines(result.usageScenarios),
                            keyPhraseLines: cleanedLines(result.keyPhrases),
                            naturalExpressionNotes: result.naturalExpressionNotes,
                            noteSpeechID: "note-\(liveSavedItem?.id.uuidString ?? "current")",
                            historyItem: liveSavedItem,
                            historySourceSummary: nil,
                            isSourceMissing: false,
                            isViewingHistoryDetail: false,
                            speechService: viewModel.speechService,
                            askingFollowUpItemID: viewModel.askingFollowUpItemID,
                            followUpErrorMessage: viewModel.followUpErrorMessage,
                            followUpErrorNeedsSettings: viewModel.followUpErrorNeedsSettings,
                            onBackToCurrent: nil,
                            onToggleFavorite: liveSavedItem.map { item in
                                { viewModel.toggleFavorite(item) }
                            },
                            onSpeak: { text, id in
                                viewModel.toggleSpeak(text: text, id: id)
                            },
                            onCopyNote: {
                                let formatted = liveSavedItem.map { HistoryClipboardFormatter.format(item: $0) }
                                    ?? HistoryClipboardFormatter.format(selectedText: viewModel.selectedText, result: result)
                                AppClipboard.copy(formatted)
                            },
                            onCopyPhrase: { phrase in
                                AppClipboard.copy(phrase)
                            },
                            onAskFollowUp: { question, item in
                                viewModel.askFollowUp(question: question, for: item)
                            },
                            onDeleteFollowUp: { turn, item in
                                viewModel.deleteFollowUp(turn, from: item)
                            },
                            onDismissFollowUpError: {
                                viewModel.clearFollowUpError()
                            },
                            onOpenSettings: onOpenSettings,
                            onRevealFollowUpBottom: {
                                scrollToFollowUpBottom(scrollProxy)
                            }
                        )
                    } else if hasSelection {
                        selectionReadyView
                    } else {
                        emptyReadyView
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .frame(maxWidth: noteMaxWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: viewModel.isKeychainAccessDenied)
            }
            .onAppear {
                lastObservedFollowUpNoteID = activeNoteHistoryItem?.id
            }
            .onChange(of: activeNoteHistoryItem?.id) { _, newID in
                lastObservedFollowUpNoteID = newID
            }
            .onChange(of: activeNoteFollowUpCount) { oldCount, newCount in
                if let currentID = activeNoteHistoryItem?.id,
                   currentID == lastObservedFollowUpNoteID,
                   newCount > oldCount {
                    scrollToFollowUpBottom(scrollProxy)
                }
            }
            .onChange(of: viewModel.askingFollowUpItemID) { _, newValue in
                if newValue != nil, newValue == activeNoteHistoryItem?.id {
                    scrollToFollowUpBottom(scrollProxy)
                }
            }
        }
    }

    private var activeNoteHistoryItem: LookupHistoryItem? {
        if let selectedHistoryItem {
            return selectedHistoryItem
        }
        if viewModel.explanation != nil {
            return liveLatestSavedLookup
        }
        return nil
    }

    private var activeNoteFollowUpCount: Int {
        activeNoteHistoryItem?.followUps.count ?? 0
    }

    private func scrollToFollowUpBottom(_ proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo("follow-up-bottom", anchor: .bottom)
        } else {
            withAnimation(.easeOut(duration: 0.22)) {
                proxy.scrollTo("follow-up-bottom", anchor: .bottom)
            }
        }
    }

    private var previewModeNotice: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.caption)
                .foregroundStyle(.teal)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.aiServiceStatus.title)
                    .font(.caption.weight(.semibold))
                Text(viewModel.aiServiceStatus.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.teal.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.teal.opacity(0.22), lineWidth: 0.5)
        }
    }

    private var liveRequirementBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Live provider needed for this reading", systemImage: "lock.open")
                .font(.subheadline.weight(.semibold))
            Text("Demo articles can use Preview so you can try the app. For your own imported text, screenshots, and PDFs, connect your AI provider in Settings.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                onOpenSettings()
            } label: {
                Label("Open Settings", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.teal.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.teal.opacity(0.28), lineWidth: 0.5)
        }
    }

    private func inlineFailureBanner(_ failure: ExplanationFailure) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(failure.title, systemImage: "exclamationmark.triangle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
            Text(failure.message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            if let diagnostic = failure.diagnostic {
                DiagnosticSuggestionList(diagnostic: diagnostic)
            }
            HStack(spacing: 8) {
                if failure.kind != .selectionTooLarge {
                    Button {
                        viewModel.retryExplanation()
                    } label: {
                        Label("Retry", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(!hasSelection || viewModel.isExplaining)
                }

                if failure.kind == .missingAPIKey
                    || failure.kind == .requestFailed
                    || failure.kind == .parseFailed
                    || failure.kind == .system {
                    Button {
                        onOpenSettings()
                    } label: {
                        Label("Open Settings", systemImage: "gearshape")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.orange.opacity(0.35), lineWidth: 0.5)
        }
    }

    private var explainingSkeletonState: some View {
        VStack(alignment: .leading, spacing: 18) {
            QuotedPassageBlock(text: viewModel.selectedText)

            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Analyzing with \(viewModel.aiPathSummary)...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ExplanationSkeletonView()
        }
    }

    private var selectionReadyView: some View {
        let contextWordCount = TextMetrics.analyze(viewModel.surroundingContext).wordCount
        let isLoadingSelection = viewModel.speechService.loadingSpeechID == "selection"
        let isSpeakingSelection = viewModel.speechService.isSpeaking
            && viewModel.speechService.activeSpeechID == "selection"
        let needsSetup = viewModel.aiServiceStatus.mode == .missingKey

        return VStack(alignment: .leading, spacing: 16) {
            QuotedPassageBlock(text: viewModel.selectedText)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.teal)
                        .frame(width: 6, height: 6)
                    Text(viewModel.selectedDocument?.kind == .pdf ? "PDF selection ready" : "Selection ready")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.primary)
                        .fixedSize()

                    if contextWordCount > 0 {
                        Text("· Context ready · \(contextWordCount) words")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .fixedSize()
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.teal)
                            .frame(width: 6, height: 6)
                        Text(viewModel.selectedDocument?.kind == .pdf ? "PDF selection ready" : "Selection ready")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    if contextWordCount > 0 {
                        Text("Context ready · \(contextWordCount) words")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .padding(.leading, 12)
                    }
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    explainReadyButton(needsSetup: needsSetup)
                        .fixedSize()
                    listenReadyButton(isLoading: isLoadingSelection, isSpeaking: isSpeakingSelection)
                        .fixedSize()
                }

                VStack(alignment: .leading, spacing: 8) {
                    explainReadyButton(needsSetup: needsSetup)
                        .fixedSize()
                    listenReadyButton(isLoading: isLoadingSelection, isSpeaking: isSpeakingSelection)
                        .fixedSize()
                }
            }
        }
    }

    private func explainReadyButton(needsSetup: Bool) -> some View {
        Button {
            if needsSetup {
                onOpenSettings()
            } else {
                viewModel.explainSelection()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: needsSetup ? "gearshape" : "sparkles")
                Text(needsSetup ? "Open Settings to Explain" : "Explain Selection")
                    .fontWeight(.semibold)
                    .lineLimit(1)
                if !needsSetup {
                    Text("⌘↩")
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.white.opacity(0.18), in: Capsule())
                }
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(.teal)
    }

    private func listenReadyButton(isLoading: Bool, isSpeaking: Bool) -> some View {
        Button {
            viewModel.toggleSpeak(text: viewModel.selectedText, id: "selection")
        } label: {
            if isLoading {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Generating...")
                }
            } else {
                Label(
                    isSpeaking ? "Stop" : "Listen",
                    systemImage: isSpeaking ? "stop.fill" : "speaker.wave.2"
                )
            }
        }
        .buttonStyle(.bordered)
        .help(isLoading ? "Generating speech… (click to cancel)" : (isSpeaking ? "Stop speaking" : "Listen to selection"))
    }

    private var emptyReadyView: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "text.quote")
                .font(.title2)
                .foregroundStyle(.teal.opacity(0.85))
                .padding(.bottom, 2)

            Text("Select English to Explain")
                .font(.headline)

            Text("Highlight a word, phrase, or sentence in the reader, then click Explain or press ⌘↩.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - History Tab

    private var historyTabContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            historyStickyTopStrip
            Divider()

            if filteredHistory.isEmpty {
                historyEmptyState
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(pagedHistory) { item in
                            HistoryRow(
                                item: item,
                                sourceLabel: viewModel.sourceSummary(for: item),
                                isSelected: activeHistoryItemID == item.id,
                                onSelect: {
                                    activeTab = .explain
                                    viewModel.openHistoryItem(item)
                                },
                                onFavorite: {
                                    viewModel.toggleFavorite(item)
                                },
                                onDelete: {
                                    pendingHistoryDeletion = item
                                }
                            )
                            Divider()
                                .opacity(0.45)
                        }

                        if historyPageCount > 1 {
                            historyPagination
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                        }
                    }
                }
            }
        }
    }

    private var historyStickyTopStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                TextField("Search saved explanations...", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .font(.callout)

                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Clear search")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    historyScopePicker
                    if viewModel.selectedDocument != nil {
                        thisBookFilterButton
                    }
                    Spacer(minLength: 4)
                    filteredCountLabel
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        historyScopePicker
                        Spacer(minLength: 4)
                        filteredCountLabel
                    }
                    if viewModel.selectedDocument != nil {
                        thisBookFilterButton
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var historyScopePicker: some View {
        Picker("Scope", selection: $historyFilter) {
            ForEach(HistoryFilterScope.allCases) { scope in
                Text(scope.title).tag(scope)
            }
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .fixedSize()
    }

    private var thisBookFilterButton: some View {
        Button {
            showCurrentDocumentOnly.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: showCurrentDocumentOnly ? "book.fill" : "book")
                    .font(.caption2)
                Text("This Book")
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                Text("\(currentBookMatchCount)")
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(showCurrentDocumentOnly ? Color.white.opacity(0.85) : Color.secondary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .foregroundStyle(showCurrentDocumentOnly ? Color.white : Color.primary)
            .background(
                showCurrentDocumentOnly ? Color.teal : Color.primary.opacity(0.06),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
        .fixedSize()
        .help("Show only saved explanations from the current document")
    }

    private var filteredCountLabel: some View {
        Text("\(filteredHistory.count)")
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
            .fixedSize()
    }

    private var historyEmptyState: some View {
        let hasActiveFilters = !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || historyFilter != .all
            || showCurrentDocumentOnly

        return VStack(spacing: 12) {
            ContentUnavailableView(
                hasActiveFilters ? "No Matching History" : "No History Yet",
                systemImage: "clock.arrow.circlepath",
                description: Text(
                    hasActiveFilters
                        ? "No saved explanations match your current search or filters."
                        : "Explained words and passages are saved here automatically for later review."
                )
            )

            if hasActiveFilters {
                Button("Clear Filters") {
                    searchQuery = ""
                    historyFilter = .all
                    showCurrentDocumentOnly = false
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var historyPagination: some View {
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
                Text("Page \(historyPage) / \(historyPageCount)")
                    .monospacedDigit()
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
                .monospacedDigit()
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    // MARK: - Derived Data & Helpers

    private var filteredHistory: [LookupHistoryItem] {
        HistoryQuery.filter(
            viewModel.repository.history,
            scope: historyFilter,
            documentID: (showCurrentDocumentOnly && viewModel.selectedDocument != nil) ? viewModel.selectedDocument?.id : nil,
            searchQuery: searchQuery
        )
    }

    private var currentBookMatchCount: Int {
        guard let documentID = viewModel.selectedDocument?.id else {
            return 0
        }
        if showCurrentDocumentOnly {
            return filteredHistory.count
        }
        return HistoryQuery.filter(
            viewModel.repository.history,
            scope: historyFilter,
            documentID: documentID,
            searchQuery: searchQuery
        ).count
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

    private var liveLatestSavedLookup: LookupHistoryItem? {
        guard let latest = viewModel.latestSavedLookup else {
            return nil
        }
        return viewModel.repository.history.first(where: { $0.id == latest.id }) ?? latest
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

    private func splitLines(_ text: String) -> [String] {
        cleanedLines(text.components(separatedBy: .newlines))
    }

    private func cleanedLines(_ lines: [String]) -> [String] {
        lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func syncForOpenedHistoryItem(_ itemID: UUID) {
        activeTab = .explain
        if viewModel.historyDetailPrefersFavoritesFilter {
            historyFilter = .favorites
        }
        revealHistoryItem(itemID)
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

// MARK: - Unified Study Note View

private struct ExplanationNoteView: View {
    let selectedText: String
    let chineseExplanation: String
    let grammarAnalysis: String
    let usageScenarioLines: [String]
    let keyPhraseLines: [String]
    let naturalExpressionNotes: String
    let noteSpeechID: String
    let historyItem: LookupHistoryItem?
    let historySourceSummary: String?
    let isSourceMissing: Bool
    let isViewingHistoryDetail: Bool
    @ObservedObject var speechService: SpeechService
    let askingFollowUpItemID: UUID?
    let followUpErrorMessage: String?
    let followUpErrorNeedsSettings: Bool
    let onBackToCurrent: (() -> Void)?
    let onToggleFavorite: (() -> Void)?
    let onSpeak: (String, String) -> Void
    let onCopyNote: () -> Void
    let onCopyPhrase: (String) -> Void
    let onAskFollowUp: (String, LookupHistoryItem) -> Void
    let onDeleteFollowUp: (ExplanationFollowUp, LookupHistoryItem) -> Void
    let onDismissFollowUpError: () -> Void
    let onOpenSettings: () -> Void
    let onRevealFollowUpBottom: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var copiedNote = false
    @State private var copiedNoteToken = UUID()
    @State private var copiedPhraseIndex: Int?
    @State private var copiedPhraseToken = UUID()

    private var isLoadingQuote: Bool {
        speechService.loadingSpeechID == noteSpeechID
    }

    private var isSpeakingQuote: Bool {
        speechService.isSpeaking && speechService.activeSpeechID == noteSpeechID
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            topActionStrip

            QuotedPassageBlock(text: selectedText)

            editorialSection(title: "中文精讲") {
                Text(displayParagraph(chineseExplanation))
                    .font(.body)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider().opacity(0.55)

            editorialSection(title: "语法解析") {
                Text(displayParagraph(grammarAnalysis))
                    .font(.body)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider().opacity(0.55)

            editorialSection(title: "场景与语气") {
                if usageScenarioLines.isEmpty {
                    Text("No details returned.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(usageScenarioLines.enumerated()), id: \.offset) { _, line in
                            HStack(alignment: .top, spacing: 9) {
                                Circle()
                                    .fill(Color.teal.opacity(0.70))
                                    .frame(width: 4.5, height: 4.5)
                                    .padding(.top, 8)
                                Text(line)
                                    .font(.body)
                                    .lineSpacing(5)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Divider().opacity(0.55)

            editorialSection(title: "可复用表达") {
                if keyPhraseLines.isEmpty {
                    Text("No details returned.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                } else {
                    PhraseCapsuleFlowLayout(spacing: 8) {
                        ForEach(Array(keyPhraseLines.enumerated()), id: \.offset) { index, phrase in
                            PhraseCapsuleChip(
                                phrase: phrase,
                                speechID: "\(noteSpeechID)-phrase-\(index)",
                                speechService: speechService,
                                isCopied: copiedPhraseIndex == index,
                                onToggleSpeak: {
                                    onSpeak(phrase, "\(noteSpeechID)-phrase-\(index)")
                                },
                                onCopy: {
                                    onCopyPhrase(phrase)
                                    let token = UUID()
                                    copiedPhraseToken = token
                                    copiedPhraseIndex = index
                                    Task { @MainActor in
                                        try? await Task.sleep(for: .seconds(1.2))
                                        if copiedPhraseToken == token {
                                            copiedPhraseIndex = nil
                                        }
                                    }
                                }
                            )
                        }
                    }
                }
            }

            Divider().opacity(0.55)

            editorialSection(title: "自然表达提示") {
                Text(displayParagraph(naturalExpressionNotes))
                    .font(.body)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let historyItem {
                FollowUpSectionView(
                    historyItem: historyItem,
                    isAsking: askingFollowUpItemID == historyItem.id,
                    errorMessage: followUpErrorMessage,
                    errorNeedsSettings: followUpErrorNeedsSettings,
                    onAskFollowUp: { question in
                        onAskFollowUp(question, historyItem)
                    },
                    onDeleteFollowUp: { turn in
                        onDeleteFollowUp(turn, historyItem)
                    },
                    onDismissError: onDismissFollowUpError,
                    onOpenSettings: onOpenSettings,
                    onRevealBottom: onRevealFollowUpBottom
                )
            }
        }
        .onChange(of: noteSpeechID) { _, _ in
            copiedNote = false
            copiedPhraseIndex = nil
        }
    }

    private var topActionStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                if isViewingHistoryDetail, let onBackToCurrent {
                    Button(action: onBackToCurrent) {
                        Label("Current", systemImage: "arrow.uturn.backward")
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color.primary.opacity(0.06), in: Capsule())
                    }
                    .buttonStyle(TactileNoteButtonStyle())
                    .fixedSize()
                    .help("Return to current explanation")
                } else {
                    Text(
                        historyItem.map {
                            "Saved · \($0.createdAt.formatted(date: .abbreviated, time: .shortened))"
                        } ?? "Explained just now"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    if let historyItem, let onToggleFavorite {
                        Button(action: onToggleFavorite) {
                            favoriteIcon(isFavorite: historyItem.isFavorite)
                                .font(.callout)
                                .foregroundStyle(historyItem.isFavorite ? Color.yellow : Color.secondary)
                                .frame(width: 28, height: 28)
                                .background(Color.primary.opacity(0.05), in: Circle())
                        }
                        .buttonStyle(TactileNoteButtonStyle())
                        .help(historyItem.isFavorite ? "Remove favorite" : "Save to favorites")
                        .accessibilityLabel(historyItem.isFavorite ? "Unfavorite" : "Favorite")
                    }

                    Button {
                        onSpeak(selectedText, noteSpeechID)
                    } label: {
                        Group {
                            if isLoadingQuote {
                                ProgressView()
                                    .controlSize(.mini)
                            } else {
                                Image(systemName: isSpeakingQuote ? "stop.fill" : "speaker.wave.2")
                                    .font(.callout)
                                    .foregroundStyle(isSpeakingQuote ? Color.white : Color.secondary)
                            }
                        }
                        .frame(width: 28, height: 28)
                        .background(
                            isSpeakingQuote
                                ? AnyShapeStyle(Color.teal)
                                : AnyShapeStyle(isLoadingQuote ? Color.teal.opacity(0.14) : Color.primary.opacity(0.05)),
                            in: Circle()
                        )
                    }
                    .buttonStyle(TactileNoteButtonStyle())
                    .help(isLoadingQuote ? "Generating speech… (click to cancel)" : (isSpeakingQuote ? "Stop pronunciation" : "Listen to passage"))
                    .accessibilityLabel(isLoadingQuote ? "Generating speech" : (isSpeakingQuote ? "Stop" : "Listen"))

                    Button {
                        onCopyNote()
                        let token = UUID()
                        copiedNoteToken = token
                        copiedNote = true
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(1.5))
                            if copiedNoteToken == token {
                                copiedNote = false
                            }
                        }
                    } label: {
                        Image(systemName: copiedNote ? "checkmark" : "doc.on.doc")
                            .font(.callout)
                            .foregroundStyle(copiedNote ? Color.green : Color.secondary)
                            .frame(width: 28, height: 28)
                            .background(
                                copiedNote ? Color.green.opacity(0.12) : Color.primary.opacity(0.05),
                                in: Circle()
                            )
                    }
                    .buttonStyle(TactileNoteButtonStyle())
                    .help("Copy formatted study note")
                    .accessibilityLabel(copiedNote ? "Copied" : "Copy note")
                }
                .fixedSize()
            }

            if isViewingHistoryDetail, let historyItem {
                HStack(spacing: 5) {
                    if isSourceMissing {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    if let historySourceSummary, !historySourceSummary.isEmpty {
                        Text(historySourceSummary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Text("·")
                    }
                    Text(historyItem.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .lineLimit(1)
                        .layoutPriority(1)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func favoriteIcon(isFavorite: Bool) -> some View {
        let icon = Image(systemName: isFavorite ? "star.fill" : "star")
        if reduceMotion {
            icon
        } else {
            icon.symbolEffect(.bounce, value: isFavorite)
        }
    }

    private func editorialSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func displayParagraph(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "No details returned." : trimmed
    }
}

private struct QuotedPassageBlock: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Capsule()
                .fill(Color.teal.opacity(0.75))
                .frame(width: 2.5)
                .padding(.vertical, 2)

            Text(displayText)
                .font(.body)
                .lineSpacing(4)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var displayText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "No selected text." : trimmed
    }
}

private struct PhraseCapsuleChip: View {
    let phrase: String
    let speechID: String
    @ObservedObject var speechService: SpeechService
    let isCopied: Bool
    let onToggleSpeak: () -> Void
    let onCopy: () -> Void

    private var isLoading: Bool {
        speechService.loadingSpeechID == speechID
    }

    private var isSpeaking: Bool {
        speechService.isSpeaking && speechService.activeSpeechID == speechID
    }

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onToggleSpeak) {
                HStack(spacing: 6) {
                    Group {
                        if isLoading {
                            ProgressView()
                                .controlSize(.mini)
                        } else {
                            Image(systemName: isSpeaking ? "stop.fill" : "speaker.wave.2")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(isSpeaking ? Color.teal : Color.secondary)
                        }
                    }
                    .frame(width: 14, height: 14)

                    Text(phrase)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(TactileNoteButtonStyle())
            .help(isLoading ? "Generating speech… (click to cancel)" : (isSpeaking ? "Stop pronunciation" : "Listen to phrase"))

            Button(action: onCopy) {
                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    .font(.caption2)
                    .foregroundStyle(isCopied ? Color.green : Color.secondary)
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(TactileNoteButtonStyle())
            .help("Copy phrase")
            .accessibilityLabel(isCopied ? "Copied phrase" : "Copy phrase")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Color.teal.opacity(isSpeaking ? 0.14 : (isLoading ? 0.10 : 0.06)),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(
                    isSpeaking ? Color.teal.opacity(0.45) : (isLoading ? Color.teal.opacity(0.32) : Color.primary.opacity(0.08)),
                    lineWidth: (isSpeaking || isLoading) ? 1 : 0.5
                )
        }
    }
}

private struct FollowUpSectionView: View {
    let historyItem: LookupHistoryItem
    let isAsking: Bool
    let errorMessage: String?
    let errorNeedsSettings: Bool
    let onAskFollowUp: (String) -> Void
    let onDeleteFollowUp: (ExplanationFollowUp) -> Void
    let onDismissError: () -> Void
    let onOpenSettings: () -> Void
    let onRevealBottom: () -> Void

    private static let quickPrompts = [
        "给两个生活例句",
        "换更口语的说法",
        "讲讲语气和潜台词"
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isInputFocused: Bool
    @State private var followUpDraft = ""
    @State private var showQuickChips = false
    @State private var blurCollapseTask: Task<Void, Never>?

    private var hasReachedLimit: Bool {
        historyItem.followUps.count >= ReaderViewModel.maxFollowUpsPerItem
    }

    private var canSubmitDraft: Bool {
        !isAsking
            && !hasReachedLimit
            && !followUpDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !historyItem.followUps.isEmpty {
                Divider().opacity(0.55)

                HStack(spacing: 6) {
                    Text("追问笔记")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("\(historyItem.followUps.count)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(historyItem.followUps.enumerated()), id: \.element.id) { index, turn in
                        FollowUpTurnRow(turn: turn) {
                            onDeleteFollowUp(turn)
                        }
                        if index < historyItem.followUps.count - 1 {
                            Divider().opacity(0.35)
                        }
                    }
                }
            }

            if isAsking {
                FollowUpThinkingView()
            }

            if let errorMessage, !errorMessage.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .padding(.top, 2)
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Button(action: onDismissError) {
                            Image(systemName: "xmark")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 20, height: 20)
                        }
                        .buttonStyle(.plain)
                        .help("Dismiss error")
                    }

                    if errorNeedsSettings {
                        Button {
                            onOpenSettings()
                        } label: {
                            Label("Open Settings", systemImage: "gearshape")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.orange.opacity(0.35), lineWidth: 0.5)
                }
            }

            Divider().opacity(0.55)

            VStack(alignment: .leading, spacing: 8) {
                if showQuickChips && !isAsking && !hasReachedLimit {
                    PhraseCapsuleFlowLayout(spacing: 6) {
                        ForEach(Self.quickPrompts, id: \.self) { prompt in
                            Button {
                                submitQuestion(prompt)
                            } label: {
                                Text(prompt)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.primary.opacity(0.045), in: Capsule())
                                    .overlay {
                                        Capsule()
                                            .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
                                    }
                            }
                            .buttonStyle(TactileNoteButtonStyle())
                        }
                    }
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 4)))
                }

                if hasReachedLimit {
                    Text("Follow-up limit reached for this note (\(ReaderViewModel.maxFollowUpsPerItem)). Delete an earlier note to ask more.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: 8) {
                        TextField("Ask a follow-up...", text: $followUpDraft)
                            .textFieldStyle(.plain)
                            .font(.callout)
                            .focused($isInputFocused)
                            .disabled(isAsking)
                            .onSubmit {
                                submitDraft()
                            }

                        Button(action: submitDraft) {
                            Image(systemName: "arrow.up")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(canSubmitDraft ? Color.white : Color.secondary.opacity(0.75))
                                .frame(width: 26, height: 26)
                                .background(
                                    canSubmitDraft ? Color.teal : Color.primary.opacity(0.08),
                                    in: Circle()
                                )
                        }
                        .buttonStyle(TactileNoteButtonStyle())
                        .disabled(!canSubmitDraft)
                        .help("Send follow-up question")
                        .accessibilityLabel("Send follow-up")
                    }
                    .padding(.leading, 12)
                    .padding(.trailing, 5)
                    .padding(.vertical, 5)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(
                                isInputFocused ? Color.teal.opacity(0.45) : Color.primary.opacity(0.08),
                                lineWidth: 0.5
                            )
                    }
                }
            }

            Color.clear
                .frame(height: 1)
                .id("follow-up-bottom")
        }
        .onChange(of: isInputFocused) { _, focused in
            blurCollapseTask?.cancel()
            if focused {
                withAnimation(reduceMotion ? .easeOut(duration: 0.12) : .easeOut(duration: 0.18)) {
                    showQuickChips = true
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(50))
                    if isInputFocused {
                        onRevealBottom()
                    }
                }
            } else {
                blurCollapseTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.18))
                    guard !Task.isCancelled, !isInputFocused else {
                        return
                    }
                    withAnimation(reduceMotion ? .easeOut(duration: 0.12) : .easeOut(duration: 0.18)) {
                        showQuickChips = false
                    }
                }
            }
        }
        .onChange(of: historyItem.id) { _, _ in
            blurCollapseTask?.cancel()
            followUpDraft = ""
            showQuickChips = false
            isInputFocused = false
        }
        .onDisappear {
            blurCollapseTask?.cancel()
        }
    }

    private func submitDraft() {
        let trimmed = followUpDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isAsking, !hasReachedLimit else {
            return
        }
        followUpDraft = ""
        submitQuestion(trimmed)
    }

    private func submitQuestion(_ question: String) {
        blurCollapseTask?.cancel()
        withAnimation(reduceMotion ? .easeOut(duration: 0.12) : .easeOut(duration: 0.18)) {
            showQuickChips = false
        }
        isInputFocused = false
        onAskFollowUp(question)
    }
}

private struct FollowUpTurnRow: View {
    let turn: ExplanationFollowUp
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                Text("Q")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.teal)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.teal.opacity(0.10), in: Capsule())

                Text(turn.question)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Permanently mounted for macOS hover safety
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .opacity(isHovering ? 0.75 : 0.0)
                .allowsHitTesting(isHovering)
                .help("Delete follow-up note")
                .accessibilityLabel("Delete follow-up note")
            }

            Text(turn.answer)
                .font(.body)
                .lineSpacing(5)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

private struct FollowUpThinkingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Thinking...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                    .frame(maxWidth: .infinity)
                    .frame(height: 16)
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.primary.opacity(0.07))
                    .frame(maxWidth: .infinity)
                    .frame(height: 16)
                    .scaleEffect(x: 0.72, y: 1, anchor: .leading)
            }
            .opacity(reduceMotion ? 0.55 : (isAnimating ? 0.85 : 0.45))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct PhraseCapsuleFlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for subview in subviews {
            let itemProposal = maxWidth.isFinite ? ProposedViewSize(width: maxWidth, height: nil) : .unspecified
            var size = subview.sizeThatFits(itemProposal)
            if maxWidth.isFinite {
                size.width = min(size.width, maxWidth)
            }
            if currentX > 0 && currentX + size.width > maxWidth {
                maxRowWidth = max(maxRowWidth, currentX - spacing)
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        if currentX > 0 {
            maxRowWidth = max(maxRowWidth, currentX - spacing)
        }
        let totalHeight = subviews.isEmpty ? 0 : currentY + rowHeight
        return CGSize(width: maxWidth.isFinite ? maxWidth : maxRowWidth, height: totalHeight)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let maxWidth = bounds.width
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let itemProposal = ProposedViewSize(width: maxWidth, height: nil)
            var size = subview.sizeThatFits(itemProposal)
            size.width = min(size.width, maxWidth)

            if currentX > bounds.minX && (currentX - bounds.minX) + size.width > maxWidth {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }

            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private struct ExplanationSkeletonView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating = false

    private let widths: [CGFloat] = [0.92, 0.78, 0.86, 0.64, 0.80]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(Array(widths.enumerated()), id: \.offset) { index, widthFraction in
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 84, height: 12)

                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.08))
                        .frame(maxWidth: .infinity)
                        .frame(height: index == 0 ? 48 : 34)
                        .scaleEffect(x: widthFraction, y: 1, anchor: .leading)
                }
            }
        }
        .opacity(reduceMotion ? 0.55 : (isAnimating ? 0.85 : 0.45))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }
}

private struct HistoryRow: View {
    let item: LookupHistoryItem
    let sourceLabel: String
    let isSelected: Bool
    let onSelect: () -> Void
    let onFavorite: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button(action: onSelect) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.selectedText)
                        .font(.callout.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(item.explanationSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 6) {
                        Text(sourceLabel)
                            .lineLimit(1)
                        Text("·")
                        Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .lineLimit(1)
                        if isSelected {
                            Text("· Viewing")
                                .fontWeight(.medium)
                                .foregroundStyle(.teal)
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Permanently mounted action buttons for macOS hover safety
            HStack(spacing: 6) {
                Button(action: onFavorite) {
                    Image(systemName: item.isFavorite ? "star.fill" : "star")
                        .font(.caption)
                        .foregroundStyle(item.isFavorite ? Color.yellow : Color.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .opacity(item.isFavorite || isHovering || isSelected ? 1.0 : 0.35)
                .help(item.isFavorite ? "Remove favorite" : "Mark as favorite")
                .accessibilityLabel(item.isFavorite ? "Remove favorite" : "Mark as favorite")

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .opacity(isHovering || isSelected ? 0.8 : 0.0)
                .allowsHitTesting(isHovering || isSelected)
                .help("Delete history item")
                .accessibilityLabel("Delete history item")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(rowBackground)
        .onHover { hovering in
            isHovering = hovering
        }
    }

    private var rowBackground: Color {
        if isSelected {
            return Color.teal.opacity(0.08)
        }
        if isHovering {
            return Color.primary.opacity(0.035)
        }
        return Color.clear
    }
}

private struct TactileNoteButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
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
