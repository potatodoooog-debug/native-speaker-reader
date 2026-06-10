import NativeSpeakerCore
import SwiftUI

struct ExplanationPanel: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    selectionCard
                    explainButton
                    if let explanation = viewModel.explanation {
                        ExplanationResultView(result: explanation)
                    }
                    historyView
                }
                .padding()
            }
        }
    }

    private var header: some View {
        HStack {
            Label("Explain", systemImage: "sparkles")
                .font(.headline)
            Spacer()
            if viewModel.isExplaining {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding()
    }

    private var selectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Selected")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(viewModel.selectedText.isEmpty ? "Select text in the reader." : viewModel.selectedText)
                .font(.body)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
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
            Label("Explain Selection", systemImage: "text.magnifyingglass")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .disabled(viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isExplaining)
    }

    private var historyView: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("History")
                .font(.headline)
            ForEach(viewModel.repository.history.prefix(20)) { item in
                HistoryRow(item: item) {
                    viewModel.toggleFavorite(item)
                }
            }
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

private struct HistoryRow: View {
    let item: LookupHistoryItem
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text(item.selectedText)
                    .font(.callout)
                    .lineLimit(3)
                Spacer()
                Button(action: onFavorite) {
                    Image(systemName: item.isFavorite ? "star.fill" : "star")
                }
                .buttonStyle(.plain)
            }
            Text(item.explanationSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .padding(10)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary)
        }
    }
}
