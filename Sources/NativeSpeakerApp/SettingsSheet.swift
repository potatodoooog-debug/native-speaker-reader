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
                    ProviderSummaryBlock(
                        title: lastCheckedDate == nil ? "Current setup" : "Validated setup",
                        configuration: normalizedConfiguration,
                        checkedAt: lastCheckedDate
                    )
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

                    ProviderEditorField(
                        title: "Base URL",
                        placeholder: "Enter provider base URL",
                        text: $viewModel.providerConfigurationDraft.baseURL,
                        helper: "The app adds /responses or /chat/completions based on API type when needed.",
                        defaultHint: "OpenAI default: \(AIProviderConfiguration.defaultOpenAI.baseURL)"
                    )

                    ProviderEditorField(
                        title: "Model",
                        placeholder: "Enter exact model name",
                        text: $viewModel.providerConfigurationDraft.model,
                        helper: "This must match a model name supported by the selected provider.",
                        defaultHint: "OpenAI default: \(AIProviderConfiguration.defaultOpenAI.model)"
                    )
                }

                Section("API Key") {
                    APIKeySettingsBlock(viewModel: viewModel)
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
        .frame(minWidth: 520, minHeight: 620)
    }

    private var isCheckingConnection: Bool {
        if case .checking = viewModel.aiConnectionCheckStatus {
            return true
        }
        return false
    }

    private var normalizedConfiguration: AIProviderConfiguration {
        viewModel.providerConfigurationDraft.normalized
    }

    private var lastCheckedDate: Date? {
        if case .passed(let date) = viewModel.aiConnectionCheckStatus {
            return date
        }
        return nil
    }
}

private struct APIKeySettingsBlock: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: viewModel.hasSavedAPIKey ? "key.fill" : "key.slash")
                    .foregroundStyle(viewModel.hasSavedAPIKey ? .green : .secondary)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.hasSavedAPIKey ? "Key saved in Keychain" : "No key saved")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(viewModel.hasSavedAPIKey ? "Leave the field empty to keep the saved key. Paste a new key only when replacing it." : "Paste a provider API key to enable live explanations.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if viewModel.hasSavedAPIKey {
                    Button(role: .destructive) {
                        viewModel.removeAPIKey()
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                }
            }
            .padding(12)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 8) {
                Text(viewModel.hasSavedAPIKey ? "Replace API Key" : "API Key")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                SecureField(viewModel.hasSavedAPIKey ? "Paste a new key to replace" : "Paste provider API key", text: $viewModel.apiKeyDraft)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)

                Text("Save stores provider settings. Check Connection saves a pasted new key before validating it.")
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
        }
        .padding(.vertical, 4)
    }
}

private struct ProviderSummaryBlock: View {
    var title: String
    var configuration: AIProviderConfiguration
    var checkedAt: Date?

    private var normalizedConfiguration: AIProviderConfiguration {
        configuration.normalized
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: checkedAt == nil ? "point.3.connected.trianglepath.dotted" : "checkmark.seal.fill")
                    .foregroundStyle(iconColor)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                if let checkedAt {
                    Text(checkedAt.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                SummaryRow(label: "Provider", value: normalizedConfiguration.providerKind.title)
                SummaryRow(label: "API type", value: normalizedConfiguration.endpointKind.title)
                SummaryRow(label: "Model", value: normalizedConfiguration.model.isEmpty ? "Not set" : normalizedConfiguration.model)
                SummaryRow(label: "Endpoint host", value: normalizedConfiguration.redactedEndpointSummary)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
    }

    private var iconColor: Color {
        checkedAt == nil ? .secondary : .green
    }
}

private struct SummaryRow: View {
    var label: String
    var value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 92, alignment: .leading)
            Text(value)
                .fontWeight(.medium)
                .textSelection(.enabled)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .font(.caption)
    }
}

private struct ProviderEditorField: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    var helper: String
    var defaultHint: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                Text(defaultHint)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            TextField(placeholder, text: $text)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .frame(maxWidth: .infinity)

            Text(helper)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
