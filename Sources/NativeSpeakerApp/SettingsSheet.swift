import NativeSpeakerCore
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case models
    case voice
    case general

    var id: String { rawValue }
    var title: String {
        switch self {
        case .models: "Models"
        case .voice: "Voice"
        case .general: "General"
        }
    }
}

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var viewModel: ReaderViewModel
    var initialTab: SettingsTab = .models
    var manageSessionLifecycle: Bool = true
    var onCheckForUpdates: () -> Void = {}

    @State private var activeTab: SettingsTab
    @State private var showingAdvanced = false
    @State private var showDraftKeyPlaintext = false
    @State private var showingModelsPopover = false

    init(
        viewModel: ReaderViewModel,
        initialTab: SettingsTab = .models,
        manageSessionLifecycle: Bool = true,
        onCheckForUpdates: @escaping () -> Void = {}
    ) {
        self.viewModel = viewModel
        self.initialTab = initialTab
        self.manageSessionLifecycle = manageSessionLifecycle
        self.onCheckForUpdates = onCheckForUpdates
        self._activeTab = State(initialValue: initialTab)
    }

    var body: some View {
        VStack(spacing: 0) {
            topTabBar
            Divider()

            Group {
                switch activeTab {
                case .models:
                    modelsTabContent
                case .voice:
                    voiceTabContent
                case .general:
                    generalTabContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 680, idealWidth: 720, minHeight: 540, idealHeight: 640)
        .onAppear {
            if manageSessionLifecycle {
                viewModel.beginSettingsSession()
            }
            showingAdvanced = selectedPreset.requiresManualConnectionDetails
            showDraftKeyPlaintext = false
        }
        .onDisappear {
            stopSettingsSample()
            showDraftKeyPlaintext = false
            if manageSessionLifecycle {
                viewModel.cancelSettingsEdits()
            }
        }
        .onChange(of: viewModel.selectedProviderPresetID) { _, _ in
            showDraftKeyPlaintext = false
            showingModelsPopover = false
            if selectedPreset.requiresManualConnectionDetails {
                showingAdvanced = true
            } else if !selectedPreset.isModified(from: viewModel.providerConfigurationDraft) {
                showingAdvanced = false
            }
        }
        .onChange(of: viewModel.apiKeyDraft) { _, newValue in
            if newValue.isEmpty {
                showDraftKeyPlaintext = false
            }
        }
        .onChange(of: viewModel.hasSavedAPIKey) { _, _ in
            if viewModel.apiKeyDraft.isEmpty {
                showDraftKeyPlaintext = false
            }
        }
        .onChange(of: activeTab) { _, newTab in
            if newTab != .voice {
                stopSettingsSample()
            }
        }
    }

    // MARK: - Top Navigation Bar

    private var topTabBar: some View {
        ZStack {
            Picker("Settings Section", selection: $activeTab) {
                ForEach(SettingsTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(width: 264)

            HStack {
                Spacer()
                Button("Done") {
                    if manageSessionLifecycle {
                        viewModel.cancelSettingsEdits()
                    }
                    dismiss()
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 48)
        .background(Color.primary.opacity(0.015))
    }

    // MARK: - Tab 1: Models (Master-Detail)

    private var modelsTabContent: some View {
        HStack(spacing: 0) {
            providerSidebar
            Divider()
            providerDetailPane
        }
    }

    private var providerSidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(AIProviderCategory.allCases, id: \.self) { category in
                    let presets = AIProviderPreset.presets(in: category)
                    if !presets.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(category.rawValue.uppercased())
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .padding(.horizontal, 8)
                                .padding(.bottom, 2)

                            ForEach(presets) { preset in
                                ProviderSidebarRow(
                                    preset: preset,
                                    isSelected: viewModel.selectedProviderPresetID == preset.id,
                                    isActive: viewModel.activeProviderPresetID == preset.id,
                                    hasSavedKey: viewModel.savedPresetIDsWithKeys.contains(preset.id),
                                    hasActiveKey: viewModel.hasSavedActiveAPIKey
                                ) {
                                    viewModel.selectSettingsProviderPreset(preset)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
        }
        .frame(width: 188)
        .frame(maxHeight: .infinity)
        .background(Color.primary.opacity(0.025))
    }

    private var providerDetailPane: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        providerHeaderStrip
                        apiKeyCard
                        modelCard
                        statusAndDiagnosticArea
                            .id("settings-status-banner")
                        advancedCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                }
                .onAppear {
                    if case .failed = viewModel.aiConnectionCheckStatus {
                        scrollToStatusBanner(scrollProxy)
                    }
                }
                .onChange(of: viewModel.aiConnectionCheckStatus) { _, newStatus in
                    if case .failed = newStatus {
                        scrollToStatusBanner(scrollProxy)
                    } else if case .passed = newStatus {
                        scrollToStatusBanner(scrollProxy)
                    }
                }
            }

            Divider()
            stickyActionBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func scrollToStatusBanner(_ proxy: ScrollViewProxy) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            if reduceMotion {
                proxy.scrollTo("settings-status-banner", anchor: .bottom)
            } else {
                withAnimation(.easeOut(duration: 0.18)) {
                    proxy.scrollTo("settings-status-banner", anchor: .bottom)
                }
            }
        }
    }

    private var providerHeaderStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Text(selectedPreset.title)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                    .layoutPriority(1)

                providerStatusBadge

                Spacer(minLength: 8)

                if !selectedPreset.regions.isEmpty {
                    RegionCapsuleSwitcher(
                        regions: selectedPreset.regions,
                        activeRegionID: selectedPreset.activeRegion(for: viewModel.providerConfigurationDraft.baseURL)?.id
                    ) { region in
                        viewModel.selectProviderRegion(region)
                    }
                }

                if let consoleURL = selectedPreset.consoleURL(for: viewModel.providerConfigurationDraft.baseURL) {
                    Link(destination: consoleURL) {
                        HStack(spacing: 3) {
                            Text("Get Key")
                            Image(systemName: "arrow.up.right")
                                .font(.caption2.weight(.semibold))
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.teal)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.teal.opacity(0.08), in: Capsule())
                        .overlay {
                            Capsule()
                                .stroke(Color.teal.opacity(0.24), lineWidth: 0.5)
                        }
                    }
                    .buttonStyle(.plain)
                    .help("Open \(selectedPreset.title) API key console")
                }
            }

            Text(selectedPreset.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var providerStatusBadge: some View {
        if viewModel.selectedProviderPresetID == viewModel.activeProviderPresetID {
            if viewModel.hasSavedActiveAPIKey {
                StatusBadgePill(title: "Active", tint: .green)
            } else {
                StatusBadgePill(title: "Needs Key", tint: .orange)
            }
        } else if viewModel.hasSavedAPIKey {
            StatusBadgePill(title: "Key Saved", tint: .secondary)
        }
    }

    private var apiKeyCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    Text("API Key")
                        .font(.subheadline.weight(.semibold))

                    Spacer(minLength: 8)

                    if viewModel.hasSavedAPIKey {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                            Text("Saved in Keychain")
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(.green)

                        Button(role: .destructive) {
                            viewModel.removeAPIKey()
                        } label: {
                            Text("Remove")
                                .font(.caption.weight(.medium))
                        }
                        .buttonStyle(.borderless)
                        .controlSize(.small)
                    }
                }

                HStack(spacing: 6) {
                    Group {
                        if showDraftKeyPlaintext && !viewModel.apiKeyDraft.isEmpty {
                            TextField(
                                "",
                                text: $viewModel.apiKeyDraft,
                                prompt: Text(apiKeyFieldPrompt)
                            )
                        } else {
                            SecureField(
                                "",
                                text: $viewModel.apiKeyDraft,
                                prompt: Text(apiKeyFieldPrompt)
                            )
                        }
                    }
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: .infinity)

                    Button {
                        showDraftKeyPlaintext.toggle()
                    } label: {
                        Image(systemName: showDraftKeyPlaintext ? "eye.slash" : "eye")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 26, height: 24)
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.apiKeyDraft.isEmpty)
                    .opacity(viewModel.apiKeyDraft.isEmpty ? 0.35 : 0.9)
                    .help(showDraftKeyPlaintext ? "Hide newly pasted key" : "Show newly pasted key")
                    .accessibilityLabel(showDraftKeyPlaintext ? "Hide draft API key" : "Show draft API key")
                }

                if viewModel.isDemoMode && !viewModel.hasSavedAPIKey {
                    Text("Demo mode uses built-in preview notes until a key is saved for live explanations.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var apiKeyFieldPrompt: String {
        viewModel.hasSavedAPIKey
            ? "Paste new key to replace saved key"
            : "Paste \(selectedPreset.title) API key"
    }

    private var modelCard: some View {
        let discoveredModels = viewModel.discoveredModelsByPresetID[selectedPreset.id] ?? []
        let canFetchModels = viewModel.hasSavedAPIKey
            || !viewModel.apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return SettingsCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    Text("Model")
                        .font(.subheadline.weight(.semibold))

                    Spacer(minLength: 8)

                    if !discoveredModels.isEmpty {
                        Button {
                            showingModelsPopover.toggle()
                        } label: {
                            HStack(spacing: 4) {
                                Text("\(discoveredModels.count) available")
                                    .monospacedDigit()
                                Image(systemName: "chevron.down")
                                    .font(.caption2)
                            }
                            .font(.caption.weight(.medium))
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .popover(isPresented: $showingModelsPopover, arrowEdge: .bottom) {
                            ModelDiscoveryPopover(
                                models: discoveredModels,
                                selectedModel: viewModel.providerConfigurationDraft.model
                            ) { chosen in
                                viewModel.providerConfigurationDraft.model = chosen
                                viewModel.providerDraftDidChange()
                                showingModelsPopover = false
                            }
                        }
                    }

                    Button {
                        viewModel.fetchAvailableModels()
                    } label: {
                        HStack(spacing: 5) {
                            ZStack {
                                if viewModel.isFetchingModels {
                                    ProgressView()
                                        .controlSize(.mini)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.caption2.weight(.semibold))
                                }
                            }
                            .frame(width: 13, height: 13)

                            Text("Fetch")
                        }
                        .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(!canFetchModels || viewModel.isFetchingModels)
                    .help("Fetch available models from \(selectedPreset.title)")
                }

                TextField(
                    "",
                    text: $viewModel.providerConfigurationDraft.model,
                    prompt: Text(modelFieldPrompt)
                )
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .onChange(of: viewModel.providerConfigurationDraft.model) { _, _ in
                    viewModel.providerDraftDidChange()
                }

                if !selectedPreset.recommendedModels.isEmpty {
                    SettingsChipFlowLayout(spacing: 6) {
                        ForEach(selectedPreset.recommendedModels) { recommendation in
                            let isCurrent = viewModel.providerConfigurationDraft.model
                                .trimmingCharacters(in: .whitespacesAndNewlines) == recommendation.id

                            Button {
                                viewModel.providerConfigurationDraft.model = recommendation.id
                                viewModel.providerDraftDidChange()
                            } label: {
                                HStack(spacing: 5) {
                                    Text(recommendation.id)
                                        .font(.caption.weight(isCurrent ? .semibold : .medium))
                                    if let label = recommendation.label {
                                        Text(label)
                                            .font(.caption2)
                                            .foregroundStyle(isCurrent ? Color.teal : Color.secondary)
                                    }
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(
                                    isCurrent ? Color.teal.opacity(0.14) : Color.primary.opacity(0.045),
                                    in: Capsule()
                                )
                                .overlay {
                                    Capsule()
                                        .strokeBorder(
                                            isCurrent ? Color.teal.opacity(0.45) : Color.primary.opacity(0.09),
                                            lineWidth: isCurrent ? 1.0 : 0.5
                                        )
                                }
                            }
                            .buttonStyle(SettingsTactileButtonStyle(reduceMotion: reduceMotion))
                        }
                    }
                }

                if let discoveryMessage = viewModel.modelDiscoveryMessage, !discoveryMessage.isEmpty {
                    Text(discoveryMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var modelFieldPrompt: String {
        selectedPreset.configuration.model.isEmpty
            ? "e.g. model-name"
            : "e.g. \(selectedPreset.configuration.model)"
    }

    private var advancedCard: some View {
        let isModified = selectedPreset.isModified(from: viewModel.providerConfigurationDraft)

        return SettingsCard {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) {
                        showingAdvanced.toggle()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: showingAdvanced ? "chevron.down" : "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 12)

                        Text("Advanced")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)

                        Text("\(normalizedConfiguration.endpointKind.title) · \(normalizedConfiguration.redactedEndpointSummary)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        Spacer(minLength: 6)

                        if isModified {
                            StatusBadgePill(title: "Modified", tint: .orange)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if showingAdvanced {
                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Base URL")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField(
                                "",
                                text: $viewModel.providerConfigurationDraft.baseURL,
                                prompt: Text(selectedPreset.configuration.baseURL.isEmpty ? "https://api.example.com/v1" : selectedPreset.configuration.baseURL)
                            )
                            .labelsHidden()
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: viewModel.providerConfigurationDraft.baseURL) { _, _ in
                                viewModel.providerDraftDidChange()
                            }
                            Text("Appends /chat/completions, /responses, or /messages automatically.")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }

                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Protocol")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Picker("Protocol", selection: $viewModel.providerConfigurationDraft.endpointKind) {
                                    ForEach(AIEndpointKind.allCases) { kind in
                                        Text(kind.title).tag(kind)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .fixedSize()
                                .onChange(of: viewModel.providerConfigurationDraft.endpointKind) { _, _ in
                                    viewModel.providerDraftDidChange()
                                }
                            }

                            Spacer(minLength: 8)

                            if !selectedPreset.requiresManualConnectionDetails && isModified {
                                Button {
                                    viewModel.resetSelectedPresetToDefault()
                                } label: {
                                    Label("Reset Default", systemImage: "arrow.counterclockwise")
                                        .font(.caption.weight(.medium))
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    @ViewBuilder
    private var statusAndDiagnosticArea: some View {
        if let settingsErrorMessage = viewModel.settingsErrorMessage {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text("设置未能保存")
                        .font(.subheadline.weight(.semibold))
                    Text(settingsErrorMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.orange.opacity(0.32), lineWidth: 0.5)
            }
        } else if case .passed(let checkedDate, let latencyMs) = viewModel.aiConnectionCheckStatus {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                Text("Connected")
                    .font(.subheadline.weight(.semibold))
                if let latencyMs {
                    Text("· \(latencyMs) ms")
                        .font(.subheadline.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Text(checkedDate.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.green.opacity(0.28), lineWidth: 0.5)
            }
        } else if case .failed(let failure) = viewModel.aiConnectionCheckStatus {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(failure.title)
                            .font(.subheadline.weight(.semibold))
                        Text(failure.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)

                    let hasUsableKey = viewModel.hasSavedAPIKey
                        || !viewModel.apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    if hasUsableKey
                        && (viewModel.selectedProviderPresetID != viewModel.activeProviderPresetID
                            || viewModel.providerConfigurationDraft.normalized != viewModel.activeProviderConfiguration.normalized
                            || !viewModel.apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                        Button("Activate Anyway") {
                            viewModel.activateSavedProvider(viewModel.selectedProviderPresetID)
                        }
                        .buttonStyle(.borderless)
                        .font(.caption.weight(.medium))
                    }
                }

                if let diagnostic = failure.diagnostic {
                    DiagnosticSuggestionList(diagnostic: diagnostic)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.orange.opacity(0.32), lineWidth: 0.5)
            }
        }
    }

    private var stickyActionBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(viewModel.hasSavedActiveAPIKey ? Color.green : Color.secondary.opacity(0.5))
                    .frame(width: 6, height: 6)
                Text("Active: \(viewModel.activeSettingsFooterSummary)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer(minLength: 8)

            if viewModel.hasUnsavedSettingsChanges {
                Button("Save") {
                    _ = viewModel.saveSelectedProviderOnly()
                }
                .buttonStyle(.bordered)
                .disabled(isCheckingConnection)
            } else if viewModel.hasSavedAPIKey && viewModel.selectedProviderPresetID != viewModel.activeProviderPresetID {
                Button("Use Provider") {
                    viewModel.activateSavedProvider(viewModel.selectedProviderPresetID)
                }
                .buttonStyle(.bordered)
                .disabled(isCheckingConnection)
            }

            Button {
                viewModel.testAndActivateSelectedProvider()
            } label: {
                HStack(spacing: 6) {
                    ZStack {
                        if isCheckingConnection {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.caption)
                        }
                    }
                    .frame(width: 14, height: 14)

                    Text(isCheckingConnection ? "Testing..." : "Test & Activate")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
            .keyboardShortcut(.defaultAction)
            .disabled(isCheckingConnection)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color.primary.opacity(0.015))
    }

    // MARK: - Tab 2: Voice

    private var voiceTabContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SettingsCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center, spacing: 12) {
                            Text("Voice Engine")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Picker("Voice Engine", selection: $viewModel.readerPreferences.speechEngine) {
                                ForEach(SpeechEngineKind.allCases) { engine in
                                    Text(engine.title).tag(engine)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .fixedSize()
                            .onChange(of: viewModel.readerPreferences.speechEngine) { _, _ in
                                stopSettingsSample()
                            }
                        }

                        Text(viewModel.readerPreferences.speechEngine.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)

                        if !viewModel.readerPreferences.speechEngine.isOnline {
                            let voiceInfo = SpeechService.installedOfflineVoiceQuality(for: viewModel.readerPreferences.speechAccent)
                            Divider()
                            HStack {
                                Text("Current voice")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(voiceInfo.voiceName) (\(voiceInfo.qualityLabel))")
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                            }
                            if voiceInfo.isCompactOnly {
                                Text("Tip: Download free Enhanced/Premium voices in System Settings → Accessibility → Spoken Content for warmer offline speech.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        } else {
                            Divider()

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Style")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Picker("Style", selection: $viewModel.readerPreferences.speechStyle) {
                                    ForEach(SpeechStylePreset.allCases) { style in
                                        Text(style.title).tag(style)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .onChange(of: viewModel.readerPreferences.speechStyle) { _, _ in
                                    stopSettingsSample()
                                }
                            }

                            SpeechAPIKeyBlock(viewModel: viewModel)

                            if viewModel.readerPreferences.speechEngine == .custom {
                                DisclosureGroup("Custom speech endpoint") {
                                    VStack(alignment: .leading, spacing: 10) {
                                        TextField(
                                            "",
                                            text: $viewModel.readerPreferences.speechCustomConfiguration.baseURL,
                                            prompt: Text("https://api.example.com/v1")
                                        )
                                        .labelsHidden()
                                        .textFieldStyle(.roundedBorder)

                                        TextField(
                                            "",
                                            text: $viewModel.readerPreferences.speechCustomConfiguration.model,
                                            prompt: Text("gpt-4o-mini-tts")
                                        )
                                        .labelsHidden()
                                        .textFieldStyle(.roundedBorder)

                                        TextField(
                                            "",
                                            text: $viewModel.readerPreferences.speechCustomConfiguration.voice,
                                            prompt: Text("coral")
                                        )
                                        .labelsHidden()
                                        .textFieldStyle(.roundedBorder)
                                    }
                                    .padding(.top, 6)
                                }
                            }
                        }
                    }
                }

                SettingsCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center, spacing: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Accent")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Picker("Accent", selection: $viewModel.readerPreferences.speechAccent) {
                                    ForEach(SpeechAccent.allCases) { accent in
                                        Text(accent.title).tag(accent)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .onChange(of: viewModel.readerPreferences.speechAccent) { _, _ in
                                    stopSettingsSample()
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Speed")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Picker("Speed", selection: $viewModel.readerPreferences.speechRate) {
                                    ForEach(SpeechRatePreset.allCases) { rate in
                                        Text(rate.title).tag(rate)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .onChange(of: viewModel.readerPreferences.speechRate) { _, _ in
                                    stopSettingsSample()
                                }
                            }
                        }

                        Divider()

                        let isLoadingSample = viewModel.speechService.loadingSpeechID == "settings-sample"
                        let isPlayingSample = viewModel.speechService.isSpeaking
                            && viewModel.speechService.activeSpeechID == "settings-sample"

                        HStack(spacing: 12) {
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
                                HStack(spacing: 6) {
                                    ZStack {
                                        if isLoadingSample {
                                            ProgressView()
                                                .controlSize(.small)
                                        } else {
                                            Image(systemName: isPlayingSample ? "stop.fill" : "speaker.wave.2")
                                                .font(.caption)
                                        }
                                    }
                                    .frame(width: 14, height: 14)

                                    Text(isLoadingSample ? "Generating..." : (isPlayingSample ? "Stop Sample" : "Test Voice"))
                                }
                            }
                            .buttonStyle(.bordered)

                            Spacer()

                            HStack(spacing: 8) {
                                Text("Audio Cache:")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(ByteCountFormatter.string(fromByteCount: Int64(viewModel.speechCacheByteCount), countStyle: .file))
                                    .font(.caption.weight(.medium))
                                    .monospacedDigit()
                                    .foregroundStyle(.primary)
                                Button("Clear") {
                                    viewModel.clearSpeechCache()
                                }
                                .buttonStyle(.borderless)
                                .controlSize(.small)
                                .disabled(viewModel.speechCacheByteCount == 0)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 580)
            .padding(22)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Tab 3: General

    private var generalTabContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SettingsCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Updates")
                            .font(.subheadline.weight(.semibold))

                        VStack(spacing: 9) {
                            SettingsKeyValueRow(label: "Version", value: viewModel.currentAppVersionDisplay, monospacedDigits: true)
                            SettingsKeyValueRow(label: "Install mode", value: viewModel.updateInstallationMode.displayTitle)
                            SettingsKeyValueRow(label: "Status", value: viewModel.updateSettingsStatusSummary)
                        }

                        Divider()

                        HStack(alignment: .center) {
                            Toggle("Automatically check for updates", isOn: $viewModel.automaticallyChecksForUpdates)
                                .font(.callout)
                            Spacer()
                            Button {
                                onCheckForUpdates()
                                dismiss()
                            } label: {
                                Label("Check for Updates...", systemImage: "arrow.triangle.2.circlepath")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                SettingsCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Privacy")
                            .font(.subheadline.weight(.semibold))

                        VStack(spacing: 9) {
                            SettingsKeyValueRow(label: "Upload scope", value: "Selection + nearby context only")
                            SettingsKeyValueRow(label: "Speech", value: "Offline by default; online voices send target phrase only")
                            SettingsKeyValueRow(label: "Local processing", value: "PDF text, Vision OCR, library, history & audio cache")
                            SettingsKeyValueRow(label: "Update check", value: "Public GitHub repository only (optional)")
                        }
                    }
                }
            }
            .frame(maxWidth: 580)
            .padding(22)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Helpers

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
        AIProviderPreset.preset(id: viewModel.selectedProviderPresetID)
            ?? AIProviderPreset.matchingPreset(for: viewModel.providerConfigurationDraft)
    }
}

// MARK: - Supporting Components

private struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
    }
}

private struct StatusBadgePill: View {
    let title: String
    let tint: Color

    var body: some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(tint == .secondary ? .secondary : tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.12), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(tint.opacity(0.26), lineWidth: 0.5)
            }
    }
}

private struct ProviderSidebarRow: View {
    let preset: AIProviderPreset
    let isSelected: Bool
    let isActive: Bool
    let hasSavedKey: Bool
    let hasActiveKey: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: preset.iconSystemName)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isSelected ? Color.teal : Color.secondary)
                    .frame(width: 18, height: 18)

                Text(preset.title)
                    .font(.callout.weight(isSelected ? .medium : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                trailingIndicator
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 32)
            .background(backgroundFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.teal.opacity(0.38), lineWidth: 1)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(SettingsTactileButtonStyle(reduceMotion: reduceMotion))
        .onHover { hovering in
            isHovering = hovering
        }
        .help(preset.setupHint)
    }

    @ViewBuilder
    private var trailingIndicator: some View {
        if isActive && hasActiveKey {
            Circle()
                .fill(Color.green)
                .frame(width: 7, height: 7)
                .accessibilityLabel("Active")
        } else if isActive {
            Circle()
                .strokeBorder(Color.orange, lineWidth: 1.5)
                .frame(width: 7, height: 7)
                .accessibilityLabel("Active, needs API key")
        } else if hasSavedKey {
            Image(systemName: "key.fill")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Key saved")
        }
    }

    private var backgroundFill: Color {
        if isSelected {
            return Color.teal.opacity(0.13)
        }
        if isHovering {
            return Color.primary.opacity(0.045)
        }
        return Color.clear
    }
}

private struct RegionCapsuleSwitcher: View {
    let regions: [AIProviderRegionEndpoint]
    let activeRegionID: String?
    let onSelect: (AIProviderRegionEndpoint) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(regions) { region in
                let isCurrent = region.id == activeRegionID
                Button {
                    onSelect(region)
                } label: {
                    Text(region.title)
                        .font(.caption.weight(isCurrent ? .semibold : .medium))
                        .foregroundStyle(isCurrent ? .primary : .secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            isCurrent ? Color.teal.opacity(0.16) : Color.clear,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Color.primary.opacity(0.055), in: Capsule())
        .overlay {
            Capsule()
                .stroke(Color.primary.opacity(0.10), lineWidth: 0.5)
        }
    }
}

private struct ModelDiscoveryPopover: View {
    let models: [String]
    let selectedModel: String
    let onSelect: (String) -> Void

    @State private var filterText = ""

    private var filteredModels: [String] {
        let query = filterText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            return models
        }
        return models.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Filter models...", text: $filterText)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)

            if filteredModels.isEmpty {
                Text("No models match \"\(filterText)\"")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .center)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(filteredModels, id: \.self) { modelID in
                            let isCurrent = modelID == selectedModel.trimmingCharacters(in: .whitespacesAndNewlines)
                            Button {
                                onSelect(modelID)
                            } label: {
                                HStack(spacing: 6) {
                                    Text(modelID)
                                        .font(.caption.weight(isCurrent ? .semibold : .regular))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    if isCurrent {
                                        Image(systemName: "checkmark")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(Color.teal)
                                    }
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    isCurrent ? Color.teal.opacity(0.12) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 220)
            }
        }
        .padding(10)
        .frame(width: 280)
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
        if (engine == .openAI || engine == .gemini) && viewModel.isUsingSharedProviderSpeechKey {
            return "Using your saved \(engine.title) API key"
        }
        return "No speech key saved for \(engine.title)"
    }

    private var hasEffectiveKey: Bool {
        viewModel.hasSavedDedicatedSpeechAPIKey
            || ((engine == .openAI || engine == .gemini) && viewModel.isUsingSharedProviderSpeechKey)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: hasEffectiveKey ? "key.fill" : "key.slash")
                    .foregroundStyle(hasEffectiveKey ? .green : .secondary)
                    .frame(width: 18)

                Text(statusTitle)
                    .font(.caption.weight(.medium))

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
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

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
                    .font(.caption2)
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
    }
}

private struct SettingsKeyValueRow: View {
    let label: String
    let value: String
    var monospacedDigits: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 112, alignment: .leading)
            Text(value)
                .font(.caption.weight(.medium))
                .modifier(MonospacedDigitModifier(enabled: monospacedDigits))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

private struct MonospacedDigitModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.monospacedDigit()
        } else {
            content
        }
    }
}

private struct SettingsTactileButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.97 : 1.0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct SettingsChipFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for subview in subviews {
            let itemProposal = maxWidth.isFinite ? ProposedViewSize(width: maxWidth, height: nil) : .unspecified
            var size = subview.sizeThatFits(itemProposal)
            if maxWidth.isFinite {
                size.width = min(size.width, maxWidth)
            }
            if currentX > 0 && currentX + size.width > maxWidth {
                maxRowWidth = max(maxRowWidth, currentX - spacing)
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        if currentX > 0 {
            maxRowWidth = max(maxRowWidth, currentX - spacing)
        }
        let totalHeight = subviews.isEmpty ? 0 : currentY + rowHeight
        return CGSize(width: maxWidth.isFinite ? maxWidth : maxRowWidth, height: totalHeight)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let maxWidth = bounds.width
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let itemProposal = ProposedViewSize(width: maxWidth, height: nil)
            var size = subview.sizeThatFits(itemProposal)
            size.width = min(size.width, maxWidth)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
