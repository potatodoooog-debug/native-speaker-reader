import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        NavigationStack {
            Form {
                Section("OpenAI") {
                    SecureField("API Key", text: $viewModel.apiKeyDraft)
                    Text("The key is stored in Keychain on this device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Privacy") {
                    LabeledContent("Default upload scope", value: "Selection + context")
                    LabeledContent("Local processing", value: "PDF text, OCR, history")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.saveAPIKey()
                        dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 420, minHeight: 280)
    }
}
