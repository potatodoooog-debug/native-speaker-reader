import NativeSpeakerCore
import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ReaderViewModel
    var onCheckForUpdates: () -> Void = {}
    @State private var showingConnectionDetails = false

    var body: some View {
        NavigationStack {
            Form {
                if let settingsErrorMessage = viewModel.settingsErrorMessage {
                    Section {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Could Not Save Settings")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text(settingsErrorMessage)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("AI Status") {
                    LabeledContent("Mode", value: viewModel.draftAIServiceStatus.title)
                    Text(viewModel.draftAIServiceStatus.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    LabeledContent("Connection", value: viewModel.aiConnectionCheckStatus.title)
                    Text(viewModel.aiConnectionCheckStatus.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let diagnostic = connectionDiagnostic {
                        DiagnosticSuggestionList(diagnostic: diagnostic)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                    }
                    ProviderSummaryBlock(
                        title: lastCheckedDate == nil ? "Current setup" : "Validated setup",
                        configuration: normalizedConfiguration,
                        identity: viewModel.draftProviderDisplayIdentity,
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

                Section("Provider Preset") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Choose where explanations should be generated. Presets fill safe connection details only; your API key is handled separately below.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        ProviderPresetGrid(viewModel: viewModel)
                    }
                    .padding(.vertical, 4)
                }

                Section("Connection Details") {
                    DisclosureGroup(isExpanded: $showingConnectionDetails) {
                        VStack(alignment: .leading, spacing: 14) {
                            LabeledContent("Provider", value: viewModel.draftProviderDisplayIdentity.providerName)

                            Picker("Connection protocol", selection: $viewModel.providerConfigurationDraft.providerKind) {
                                ForEach(AIProviderKind.allCases) { provider in
                                    Text(provider.title).tag(provider)
                                }
                            }
                            .onChange(of: viewModel.providerConfigurationDraft.providerKind) { _, _ in
                                viewModel.providerDraftDidChange()
                            }

                            Picker("API type", selection: $viewModel.providerConfigurationDraft.endpointKind) {
                                ForEach(AIEndpointKind.allCases) { endpointKind in
                                    Text(endpointKind.title).tag(endpointKind)
                                }
                            }
                            .onChange(of: viewModel.providerConfigurationDraft.endpointKind) { _, _ in
                                viewModel.providerDraftDidChange()
                            }

                            ProviderEditorField(
                                title: "Base URL",
                                placeholder: selectedPreset.requiresManualConnectionDetails ? "Enter provider base URL" : selectedPreset.configuration.baseURL,
                                text: $viewModel.providerConfigurationDraft.baseURL,
                                helper: "The app adds /responses or /chat/completions based on API type when needed.",
                                defaultHint: "Preset: \(selectedPreset.title)"
                            )
                            .onChange(of: viewModel.providerConfigurationDraft.baseURL) { _, _ in
                                viewModel.providerDraftDidChange()
                            }

                            ProviderEditorField(
                                title: "Model",
                                placeholder: selectedPreset.requiresManualConnectionDetails ? "Enter exact model name" : selectedPreset.configuration.model,
                                text: $viewModel.providerConfigurationDraft.model,
                                helper: "This must match a model name supported by the selected provider.",
                                defaultHint: "Example: \(selectedPreset.configuration.model.isEmpty ? AIProviderConfiguration.defaultOpenAI.model : selectedPreset.configuration.model)"
                            )
                            .onChange(of: viewModel.providerConfigurationDraft.model) { _, _ in
                                viewModel.providerDraftDidChange()
                            }
                        }
                        .padding(.top, 8)
                    } label: {
                        ProviderConnectionDisclosureLabel(
                            configuration: normalizedConfiguration,
                            identity: viewModel.draftProviderDisplayIdentity
                        )
                    }
                }

                Section("API Key") {
                    APIKeySettingsBlock(viewModel: viewModel)
                }

                Section("Pronunciation") {
                    Picker("Voice Engine", selection: $viewModel.readerPreferences.speechEngine) {
                        ForEach(SpeechEngineKind.allCases) { engine in
                            Text(engine.title).tag(engine)
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: viewModel.readerPreferences.speechEngine) { _, _ in
                        stopSettingsSample()
                    }

                    Text(viewModel.readerPreferences.speechEngine.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !viewModel.readerPreferences.speechEngine.isOnline {
                        let voiceInfo = SpeechService.installedOfflineVoiceQuality(for: viewModel.readerPreferences.speechAccent)
                        LabeledContent("Current voice", value: "\(voiceInfo.voiceName) (\(voiceInfo.qualityLabel))")
                        if voiceInfo.isCompactOnly {
                            Text("Tip: Download free Enhanced/Premium voices in System Settings → Accessibility → Spoken Content for warmer offline speech.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } else {
                        Picker("Style", selection: $viewModel.readerPreferences.speechStyle) {
                            ForEach(SpeechStylePreset.allCases) { style in
                                Text(style.title).tag(style)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: viewModel.readerPreferences.speechStyle) { _, _ in
                            stopSettingsSample()
                        }

                        SpeechAPIKeyBlock(viewModel: viewModel)

                        if viewModel.readerPreferences.speechEngine == .custom {
                            DisclosureGroup("Custom speech endpoint") {
                                VStack(alignment: .leading, spacing: 10) {
                                    TextField(
                                        "Base URL",
                                        text: $viewModel.readerPreferences.speechCustomConfiguration.baseURL,
                                        prompt: Text("https://api.example.com/v1")
                                    )
                                    .textFieldStyle(.roundedBorder)

                                    TextField(
                                        "Model",
                                        text: $viewModel.readerPreferences.speechCustomConfiguration.model,
                                        prompt: Text("gpt-4o-mini-tts")
                                    )
                                    .textFieldStyle(.roundedBorder)

                                    TextField(
                                        "Voice",
                                        text: $viewModel.readerPreferences.speechCustomConfiguration.voice,
                                        prompt: Text("coral")
                                    )
                                    .textFieldStyle(.roundedBorder)
                                }
                                .padding(.top, 6)
                            }
                        }
                    }

                    Picker("Accent", selection: $viewModel.readerPreferences.speechAccent) {
                        ForEach(SpeechAccent.allCases) { accent in
                            Text(accent.title).tag(accent)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: viewModel.readerPreferences.speechAccent) { _, _ in
                        stopSettingsSample()
                    }

                    Picker("Speed", selection: $viewModel.readerPreferences.speechRate) {
                        ForEach(SpeechRatePreset.allCases) { rate in
                            Text(rate.title).tag(rate)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: viewModel.readerPreferences.speechRate) { _, _ in
                        stopSettingsSample()
                    }

                    let isLoadingSample = viewModel.speechService.loadingSpeechID == "settings-sample"
                    let isPlayingSample = viewModel.speechService.isSpeaking
                        && viewModel.speechService.activeSpeechID == "settings-sample"
                    Button {
                        if !isLoadingSample && !isPlayingSample,
                           viewModel.readerPreferences.speechEngine.isOnline,
                           !viewModel.speechAPIKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            guard viewModel.saveSpeechAPIKeyDraft() else {
                                return
                            }
                        }
                        viewModel.toggleSpeak(
                            text: "Ohhhh, I didn't realize you meant that!",
                            id: "settings-sample"
                        )
                    } label: {
                        if isLoadingSample {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Generating...")
                            }
                        } else {
                            Label(
                                isPlayingSample ? "Stop Sample" : "Test Voice",
                                systemImage: isPlayingSample ? "stop.fill" : "speaker.wave.2"
                            )
                        }
                    }

                    LabeledContent("Audio Cache") {
                        HStack(spacing: 10) {
                            Text(ByteCountFormatter.string(fromByteCount: Int64(viewModel.speechCacheByteCount), countStyle: .file))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Button("Clear") {
                                viewModel.clearSpeechCache()
                            }
                            .buttonStyle(.borderless)
                            .disabled(viewModel.speechCacheByteCount == 0)
                        }
                    }
                }

                Section("Updates") {
                    LabeledContent("Version", value: viewModel.currentAppVersionDisplay)
                    LabeledContent("Mode", value: viewModel.updateInstallationMode.displayTitle)
                    Toggle("Automatically check for updates", isOn: $viewModel.automaticallyChecksForUpdates)
                    LabeledContent("Status", value: viewModel.updateSettingsStatusSummary)
                    Button {
                        onCheckForUpdates()
                        dismiss()
                    } label: {
                        Label("Check for Updates...", systemImage: "arrow.triangle.2.circlepath")
                    }
                }

                Section("Privacy") {
                    LabeledContent("Default upload scope", value: "Selection + context")
                    LabeledContent("Speech", value: "Offline by default; online voices send target phrase only")
                    LabeledContent("Local processing", value: "PDF text, OCR, speech, history")
                    LabeledContent("Update check", value: "Public GitHub only (optional)")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.cancelSettingsEdits()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.saveAPIKey() {
                            dismiss()
                        }
                    }
                }
            }
        }
        .frame(minWidth: 520, minHeight: 620)
        .onAppear {
            viewModel.beginSettingsSession()
            showingConnectionDetails = selectedPreset.requiresManualConnectionDetails
        }
        .onDisappear {
            stopSettingsSample()
            viewModel.cancelSettingsEdits()
        }
        .onChange(of: viewModel.selectedProviderPresetID) { _, _ in
            if selectedPreset.requiresManualConnectionDetails {
                showingConnectionDetails = true
            }
        }
    }

    private func stopSettingsSample() {
        if viewModel.speechService.activeSpeechID == "settings-sample"
            || viewModel.speechService.loadingSpeechID == "settings-sample" {
            viewModel.stopSpeech()
        }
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

    private var selectedPreset: AIProviderPreset {
        AIProviderPreset.preset(id: viewModel.selectedProviderPresetID) ?? AIProviderPreset.matchingPreset(for: viewModel.providerConfigurationDraft)
    }

    private var lastCheckedDate: Date? {
        if case .passed(let date) = viewModel.aiConnectionCheckStatus {
            return date
        }
        return nil
    }

    private var connectionDiagnostic: AIProviderDiagnostic? {
        if case .failed(let failure) = viewModel.aiConnectionCheckStatus {
            return failure.diagnostic
        }
        return nil
    }
}

private struct ProviderPresetGrid: View {
    @ObservedObject var viewModel: ReaderViewModel

    private let columns = [
        GridItem(.adaptive(minimum: 220), spacing: 10, alignment: .top)
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(AIProviderPreset.all) { preset in
                ProviderPresetButton(
                    preset: preset,
                    isSelected: viewModel.selectedProviderPresetID == preset.id
                ) {
                    viewModel.applyProviderPreset(preset)
                }
            }
        }
    }
}

private struct ProviderPresetButton: View {
    var preset: AIProviderPreset
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            buttonContent
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(preset.title) provider preset")
        .help(preset.setupHint)
    }

    private var buttonContent: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: iconName)
                .foregroundStyle(iconColor)
                .frame(width: 20)

            labelText
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 8))
        .overlay(border)
        .contentShape(RoundedRectangle(cornerRadius: 8))
    }

    private var labelText: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(preset.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(titleColor)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.92))
                }
            }

            Text(preset.subtitle)
                .font(.caption)
                .foregroundStyle(subtitleColor)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            Text(modelCaption)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundStyle(modelColor)
                .lineLimit(1)
        }
    }

    private var border: some View {
        RoundedRectangle(cornerRadius: 8)
            .stroke(borderColor, lineWidth: 1)
    }

    private var backgroundColor: Color {
        isSelected ? .accentColor : Color.secondary.opacity(0.08)
    }

    private var borderColor: Color {
        isSelected ? Color.accentColor.opacity(0.68) : Color.secondary.opacity(0.18)
    }

    private var iconColor: Color {
        isSelected ? .white : .accentColor
    }

    private var titleColor: Color {
        isSelected ? .white : .primary
    }

    private var subtitleColor: Color {
        isSelected ? Color.white.opacity(0.86) : .secondary
    }

    private var modelColor: Color {
        isSelected ? Color.white.opacity(0.82) : .secondary
    }

    private var modelCaption: String {
        preset.configuration.model.isEmpty ? "Manual model" : preset.configuration.model
    }

    private var iconName: String {
        switch preset.id {
        case AIProviderPreset.openAI.id:
            "sparkles"
        case AIProviderPreset.custom.id:
            "slider.horizontal.3"
        default:
            "server.rack"
        }
    }
}

private struct ProviderConnectionDisclosureLabel: View {
    var configuration: AIProviderConfiguration
    var identity: AIProviderDisplayIdentity

    private var normalizedConfiguration: AIProviderConfiguration {
        configuration.normalized
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .foregroundStyle(.secondary)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 4) {
                Text("Advanced connection fields")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text("\(identity.providerName) · \(identity.connectionProtocol) · \(normalizedConfiguration.endpointKind.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(normalizedConfiguration.redactedEndpointSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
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
                    Text(viewModel.hasSavedAPIKey
                         ? "Key saved for \(viewModel.draftProviderDisplayIdentity.providerName)"
                         : "No key saved for \(viewModel.draftProviderDisplayIdentity.providerName)")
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
                } else if viewModel.draftAIServiceStatus.usesPreviewExplanations {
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
    var identity: AIProviderDisplayIdentity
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
                SummaryRow(label: "Provider", value: identity.providerName)
                SummaryRow(label: "Protocol", value: identity.connectionProtocol)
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

private struct SpeechAPIKeyBlock: View {
    @ObservedObject var viewModel: ReaderViewModel

    private var engine: SpeechEngineKind {
        viewModel.readerPreferences.speechEngine
    }

    private var statusTitle: String {
        if viewModel.hasSavedDedicatedSpeechAPIKey {
            return "Dedicated key saved for \(engine.title)"
        }
        if engine == .openAI && viewModel.isUsingSharedOpenAISpeechKey {
            return "Using your saved OpenAI API key"
        }
        return "No speech key saved for \(engine.title)"
    }

    private var hasEffectiveKey: Bool {
        viewModel.hasSavedDedicatedSpeechAPIKey || (engine == .openAI && viewModel.isUsingSharedOpenAISpeechKey)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: hasEffectiveKey ? "key.fill" : "key.slash")
                    .foregroundStyle(hasEffectiveKey ? .green : .secondary)
                    .frame(width: 20)

                Text(statusTitle)
                    .font(.subheadline.weight(.medium))

                Spacer()

                if viewModel.hasSavedDedicatedSpeechAPIKey {
                    Button(role: .destructive) {
                        viewModel.removeDedicatedSpeechAPIKey()
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                }
            }
            .padding(10)
            .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))

            HStack(spacing: 8) {
                SecureField(
                    "",
                    text: $viewModel.speechAPIKeyDraft,
                    prompt: Text(viewModel.hasSavedDedicatedSpeechAPIKey ? "Paste a new speech key to replace" : "Paste \(engine.title) speech API key")
                )
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    if !viewModel.speechAPIKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        _ = viewModel.saveSpeechAPIKeyDraft()
                    }
                }

                Button("Save Key") {
                    _ = viewModel.saveSpeechAPIKeyDraft()
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.speechAPIKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if engine == .gemini {
                Text("Google AI Studio free tier includes free TTS quota; Google notes free-tier inputs may help improve their services.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let speechError = viewModel.speechKeyErrorMessage, !speechError.isEmpty {
                Text(speechError)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
}
