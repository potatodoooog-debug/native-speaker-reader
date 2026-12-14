import NativeSpeakerCore
import SwiftUI

struct RenameDocumentSheet: View {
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
