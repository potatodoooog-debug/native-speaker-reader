import NativeSpeakerCore
import SwiftUI

struct ExplanationPanel: View {
    @ObservedObject var viewModel: ReaderViewModel
    @State private var historyFilter: HistoryFilter = .all
    @State private var showCurrentDocumentOnly = false
    @State private var selectedHistoryItemID: UUID?
    @State private var detailMode: DetailMode = .current

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    aiStatusView
                    selectionCard
                    explainButton
                    inlineError
                    detailView
                    historyView
                }
                .padding()
            }
        }
        .onChange(of: viewModel.latestSavedLookup?.id) { _, newValue in
            selectedHistoryItemID = newValue
            detailMode = .current
        }
        .onChange(of: viewModel.selectedText) { _, _ in
            detailMode = .current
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

    private var selectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if hasSelection {
                Text("Selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
                Text("Select text in the reader to prepare an explanation.")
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
            viewModel.explainSelection()
        } label: {
            HStack {
                if viewModel.isExplaining {
                    ProgressView()
                        .controlSize(.small)
                }
                Label(viewModel.isExplaining ? "Explaining..." : "Explain Selection", systemImage: "text.magnifyingglass")
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .disabled(!hasSelection || viewModel.isExplaining)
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
                Button {
                    viewModel.retryExplanation()
                } label: {
                    Label("Retry", systemImage: "arrow.clockwise")
                }
                .disabled(!hasSelection || viewModel.isExplaining)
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
                    Text("\(latestSavedLookup.createdAt.formatted(date: .abbreviated, time: .shortened)) · History item selected below.")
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
        switch detailMode {
        case .current:
            if let explanation = viewModel.explanation {
                savedLookupNotice
                ExplanationResultView(result: explanation)
            } else if !hasSelection {
                waitingState
            }
        case .history:
            if let selectedHistoryItem {
                HistoryDetailView(item: selectedHistoryItem, onBack: {
                    detailMode = .current
                }) {
                    viewModel.toggleFavorite(selectedHistoryItem)
                }
            } else if let explanation = viewModel.explanation {
                savedLookupNotice
                ExplanationResultView(result: explanation)
            } else if !hasSelection {
                waitingState
            }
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
                ForEach(Array(filteredHistory.prefix(30))) { item in
                    HistoryRow(
                        item: item,
                        isSelected: selectedHistoryItemID == item.id,
                        onSelect: {
                            selectedHistoryItemID = item.id
                            detailMode = .history
                        },
                        onFavorite: {
                            viewModel.toggleFavorite(item)
                        }
                    )
                }
            }
        }
    }

    private var historyHeader: some View {
        HStack {
            Text("History")
                .font(.headline)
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
                Toggle("This Document", isOn: $showCurrentDocumentOnly)
                    .font(.caption)
                    .toggleStyle(.switch)
            }
        }
    }

    private var filteredHistory: [LookupHistoryItem] {
        viewModel.repository.history.filter { item in
            let favoriteMatch = historyFilter == .all || item.isFavorite
            let documentMatch = !showCurrentDocumentOnly || item.documentID == viewModel.selectedDocument?.id
            return favoriteMatch && documentMatch
        }
    }

    private var selectedHistoryItem: LookupHistoryItem? {
        guard let selectedHistoryItemID else {
            return nil
        }
        return filteredHistory.first { $0.id == selectedHistoryItemID }
    }

    private var hasSelection: Bool {
        !viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

private enum DetailMode {
    case current
    case history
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
            ExplanationSection(title: "使用场景", text: result.usageScenarios.joined(separator: "\n"))
            ExplanationSection(title: "重点表达", text: result.keyPhrases.joined(separator: "\n"))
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
    let onBack: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("History Detail")
                        .font(.headline)
                    Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: onBack) {
                    Label("Current", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(.bordered)
                Button(action: onFavorite) {
                    Label(item.isFavorite ? "Favorited" : "Favorite", systemImage: item.isFavorite ? "star.fill" : "star")
                }
                .buttonStyle(.bordered)
            }

            ExplanationSection(title: "Selected", text: item.selectedText)
            ExplanationSection(title: "中文精讲", text: item.explanationSummary)
            ExplanationSection(title: "语法解析", text: item.grammarNotes)
            ExplanationSection(title: "使用场景", text: item.usageScenarios)
            ExplanationSection(title: "重点表达", text: item.keyPhrases)
            ExplanationSection(title: "自然表达提示", text: item.naturalExpressionNotes)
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
}

private struct HistoryRow: View {
    let item: LookupHistoryItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.selectedText)
                        .font(.callout)
                        .lineLimit(3)
                    Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: onFavorite) {
                    Image(systemName: item.isFavorite ? "star.fill" : "star")
                }
                .buttonStyle(.plain)
            }
            Text(item.explanationSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSelected ? Color.accentColor.opacity(0.08) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.accentColor.opacity(0.55) : Color.secondary.opacity(0.18))
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }
}
