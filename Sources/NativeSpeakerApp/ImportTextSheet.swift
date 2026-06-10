import NativeSpeakerCore
import SwiftUI

struct ImportTextSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var text = ""
    let onImport: (String, String) -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Title (optional)", text: $title)
                    .textFieldStyle(.roundedBorder)
                TextEditor(text: $text)
                    .font(.body)
                    .frame(minHeight: 260)
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.quaternary)
                    }
                importSummary
            }
            .padding()
            .navigationTitle("Paste Text")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        onImport(title, text)
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .frame(minWidth: 520, minHeight: 420)
    }

    private var importSummary: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(metrics.formattedSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Title: \(ReadingTextTitle.suggestedTitle(from: text))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }

    private var metrics: TextMetrics {
        TextMetrics.analyze(text)
    }
}
