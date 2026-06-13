import NativeSpeakerCore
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

                Section("AI Provider") {
                    Picker("Provider", selection: $viewModel.providerConfigurationDraft.providerKind) {
                        ForEach(AIProviderKind.allCases) { provider in
                            Text(provider.title).tag(provider)
                        }
                    }

                    Picker("API type", selection: $viewModel.providerConfigurationDraft.endpointKind) {
                        ForEach(AIEndpointKind.allCases) { endpointKind in
                            Text(endpointKind.title).tag(endpointKind)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Base URL")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        TextField("https://api.openai.com/v1", text: $viewModel.providerConfigurationDraft.baseURL)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.large)
                            .frame(maxWidth: .infinity)

                        Text("Use the provider base URL, such as an OpenAI-compatible proxy ending in /v1. The app adds /responses or /chat/completions based on API type.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Model")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        TextField("gpt-4.1-mini", text: $viewModel.providerConfigurationDraft.model)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.large)
                            .frame(maxWidth: .infinity)

                        Text("Use the exact model name supported by the selected provider.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("API Key") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Key")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        SecureField("Paste provider API key", text: $viewModel.apiKeyDraft)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.large)
                            .frame(maxWidth: .infinity)

                        Text("Save stores the key in Keychain. Check Connection also saves this field before validating it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if viewModel.isDemoMode {
                            Text("Without a saved key, Demo uses preview explanations. After saving a valid key, Explain can call the selected provider.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if viewModel.aiServiceStatus.usesPreviewExplanations {
                            Text("The loaded sample article uses preview explanations. Save provider settings and an API key to use live explanations.")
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
