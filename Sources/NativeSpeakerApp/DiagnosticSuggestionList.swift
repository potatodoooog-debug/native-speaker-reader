import NativeSpeakerCore
import SwiftUI

struct DiagnosticSuggestionList: View {
    let diagnostic: AIProviderDiagnostic
    @State private var isRawDetailExpanded = false
    @State private var didCopyRawDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("排查建议")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(diagnostic.suggestions, id: \.self) { suggestion in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "checkmark.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 1.5)
                        Text(suggestion)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if let rawDetail = diagnostic.rawDetail, !rawDetail.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text("Server detail")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Spacer(minLength: 0)

                        if rawDetail.count > 120 {
                            Button(isRawDetailExpanded ? "Collapse" : "Expand") {
                                isRawDetailExpanded.toggle()
                            }
                            .buttonStyle(.borderless)
                            .font(.caption2)
                        }

                        Button {
                            AppClipboard.copy(rawDetail)
                            didCopyRawDetail = true
                        } label: {
                            Label(
                                didCopyRawDetail ? "Copied" : "Copy",
                                systemImage: didCopyRawDetail ? "checkmark" : "doc.on.doc"
                            )
                            .font(.caption2)
                        }
                        .buttonStyle(.borderless)
                        .task(id: didCopyRawDetail) {
                            guard didCopyRawDetail else { return }
                            try? await Task.sleep(for: .seconds(1.5))
                            didCopyRawDetail = false
                        }
                    }

                    Text(rawDetail)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(isRawDetailExpanded ? nil : 3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
                }
            }
        }
    }
}
