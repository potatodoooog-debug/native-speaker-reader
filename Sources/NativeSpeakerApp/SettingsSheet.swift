import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        NavigationStack {
            Form {
                Section("AI Status") {
                    LabeledContent("Mode", value: viewModel.aiServiceStatus.title)
                    Text(viewModel.aiServiceStatus.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    LabeledContent("Connection", value: viewModel.aiConnectionCheckStatus.title)
                    Text(viewModel.aiConnectionCheckStatus.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        viewModel.verifyAIConnection()
                    } label: {
                        if case .checking = viewModel.aiConnectionCheckStatus {
                            Label("Checking", systemImage: "hourglass")
                        } else {
                            Label("Check Connection", systemImage: "network")
                        }
                    }
                    .disabled(isCheckingConnection)
                }

                Section("OpenAI") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Key")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        SecureField("Paste OpenAI API key", text: $viewModel.apiKeyDraft)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.large)
                            .frame(maxWidth: .infinity)

                        Text("Save stores the key in Keychain. Check Connection also saves this field before validating it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if viewModel.isDemoMode {
                            Text("Without a saved key, Demo uses preview explanations. After saving a valid key, Explain can call OpenAI.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if viewModel.aiServiceStatus.usesPreviewExplanations {
                            Text("The loaded sample article uses preview explanations. Save an API key to use live explanations for your own documents.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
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

    private var isCheckingConnection: Bool {
        if case .checking = viewModel.aiConnectionCheckStatus {
            return true
        }
        return false
    }
}
