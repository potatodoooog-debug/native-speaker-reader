import NativeSpeakerCore
import SwiftUI

struct SettingsModelsTab: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var viewModel: ReaderViewModel
    @Binding var showingAdvanced: Bool
    @Binding var showDraftKeyPlaintext: Bool
    @Binding var showingModelsPopover: Bool

    private var selectedPreset: AIProviderPreset {
        AIProviderPreset.preset(id: viewModel.selectedProviderPresetID)
            ?? AIProviderPreset.matchingPreset(for: viewModel.providerConfigurationDraft)
    }

    private var normalizedConfiguration: AIProviderConfiguration {
        viewModel.providerConfigurationDraft.normalized
    }

    private var isCheckingConnection: Bool {
        if case .checking = viewModel.aiConnectionCheckStatus {
            return true
        }
        return false
    }

    var body: some View {
        HStack(spacing: 0) {
            providerSidebar
            Divider()
            providerDetailPane
        }
        .onChange(of: viewModel.modelPickerOpenToken) { _, _ in
            showingModelsPopover = true
        }
    }

    // MARK: - Sidebar (2 Groups)

    private var providerSidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(AIProviderCategory.allCases, id: \.self) { category in
                    let presets = AIProviderPreset.presets(in: category)
                    if !presets.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(category.rawValue.uppercased())
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                Text(category.chineseHint)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                            }
                            .padding(.horizontal, 8)
                            .padding(.bottom, 3)

                            ForEach(presets) { preset in
                                ProviderSidebarRow(
                                    preset: preset,
                                    isSelected: viewModel.selectedProviderPresetID == preset.id,
                                    isActive: viewModel.activeProviderPresetID == preset.id,
                                    hasSavedKey: viewModel.savedPresetIDsWithKeys.contains(preset.id),
                                    hasActiveKey: viewModel.hasSavedActiveAPIKey,
                                    isKeychainLocked: viewModel.isKeychainAccessDenied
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
        .frame(width: 196)
        .frame(maxHeight: .infinity)
        .background(Color.primary.opacity(0.025))
    }

    // MARK: - Detail Pane

    private var providerDetailPane: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        providerHeaderStrip
                        if viewModel.isKeychainAccessDenied {
                            KeychainLockedBanner(
                                actionTitle: "重新授权解锁",
                                isAuthorizing: viewModel.isAuthorizingKeychain
                            ) {
                                viewModel.authorizeKeychainAccess(resumePendingExplain: false)
                            }
                            .transition(reduceMotion ? .identity : .opacity)
                        }
                        apiKeyCard
                        modelCard
                        statusAndDiagnosticArea
                            .id("settings-status-banner")
                        advancedCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: viewModel.isKeychainAccessDenied)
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
                withAnimation(.easeOut(duration: 0.16)) {
                    proxy.scrollTo("settings-status-banner", anchor: .bottom)
                }
            }
        }
    }

    private var providerHeaderStrip: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 8) {
                Text(selectedPreset.title)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .layoutPriority(1)

                providerStatusBadge

                Spacer(minLength: 6)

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
                        .padding(.horizontal, 9)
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
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }

    @ViewBuilder
    private var providerStatusBadge: some View {
        if viewModel.selectedProviderPresetID == viewModel.activeProviderPresetID {
            if viewModel.hasSavedActiveAPIKey {
                if viewModel.isKeychainAccessDenied {
                    StatusBadgePill(title: "Keychain Locked", tint: .orange)
                } else {
                    StatusBadgePill(title: "Active", tint: .green)
                }
            } else {
                StatusBadgePill(title: "Needs Key", tint: .orange)
            }
        } else if viewModel.hasSavedAPIKey {
            if viewModel.isKeychainAccessDenied {
                StatusBadgePill(title: "Keychain Locked", tint: .orange)
            } else {
                StatusBadgePill(title: "Key Saved", tint: .secondary)
            }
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
                            Image(systemName: viewModel.isKeychainAccessDenied ? "lock.shield.fill" : "checkmark.circle.fill")
                                .font(.caption2)
                            Text(viewModel.isKeychainAccessDenied ? "Locked in Keychain" : "Saved in Keychain")
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(viewModel.isKeychainAccessDenied ? .orange : .green)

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
                    Text("Demo 模式暂用内置示例，保存 Key 后启用实时精讲")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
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
        let fetchedAt = viewModel.discoveredModelsFetchedAtByPresetID[selectedPreset.id]
        let canSyncModels = viewModel.hasSavedAPIKey
            || !viewModel.apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return SettingsCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    Text("Model")
                        .font(.subheadline.weight(.semibold))

                    if !discoveredModels.isEmpty {
                        Text("已同步 \(discoveredModels.count) 个")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 8)

                    Button {
                        viewModel.fetchAvailableModels(autoOpenPicker: true, silentOnError: false)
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

                            Text("Sync")
                        }
                        .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(!canSyncModels || viewModel.isFetchingModels)
                    .help("Sync available models from \(selectedPreset.title)")
                }

                HStack(spacing: 6) {
                    TextField(
                        "",
                        text: $viewModel.providerConfigurationDraft.model,
                        prompt: Text(modelFieldPrompt)
                    )
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: .infinity)
                    .onChange(of: viewModel.providerConfigurationDraft.model) { _, _ in
                        viewModel.providerDraftDidChange()
                    }

                    Button {
                        showingModelsPopover.toggle()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Models")
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.semibold))
                        }
                        .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    .popover(isPresented: $showingModelsPopover, arrowEdge: .bottom) {
                        ModelPickerPopover(
                            recommendedModels: selectedPreset.recommendedModels,
                            discoveredModels: discoveredModels,
                            fetchedAt: fetchedAt,
                            selectedModel: viewModel.providerConfigurationDraft.model,
                            canSync: canSyncModels,
                            isFetching: viewModel.isFetchingModels,
                            onRefresh: {
                                viewModel.fetchAvailableModels(autoOpenPicker: true, silentOnError: false)
                            },
                            onSelect: { chosen in
                                viewModel.providerConfigurationDraft.model = chosen
                                viewModel.providerDraftDidChange()
                                showingModelsPopover = false
                            }
                        )
                    }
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
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
        }
    }

    private var modelFieldPrompt: String {
        selectedPreset.configuration.model.isEmpty
            ? "e.g. model-name"
            : "e.g. \(selectedPreset.configuration.model)"
    }

    private var baseURLSuffixHint: String {
        switch normalizedConfiguration.endpointKind {
        case .chatCompletions:
            "自动补全 /chat/completions"
        case .responses:
            "自动补全 /responses"
        case .anthropicMessages:
            "自动补全 /messages"
        }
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
                            HStack(alignment: .center) {
                                Text("Base URL")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Spacer()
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
                            Text(baseURLSuffixHint)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .center, spacing: 8) {
                                Text("Protocol")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)

                                if selectedPreset.allowsProtocolSelection {
                                    Spacer(minLength: 8)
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
                                } else {
                                    Spacer(minLength: 8)
                                    Text(normalizedConfiguration.endpointKind.title)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.primary)
                                    StatusBadgePill(title: "预设已锁定", tint: .secondary)
                                }
                            }

                            Text(normalizedConfiguration.endpointKind.plainChineseDescription)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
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
            .padding(12)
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
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.green.opacity(0.28), lineWidth: 0.5)
            }
        } else if case .failed(let failure) = viewModel.aiConnectionCheckStatus,
                  !(failure.kind == .keychainLocked && viewModel.isKeychainAccessDenied) {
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

                if let suggestedModel = failure.diagnostic?.suggestedModel {
                    Button {
                        viewModel.applySuggestedModelAndRetest(suggestedModel)
                    } label: {
                        Label("改用 \(suggestedModel) 并重测", systemImage: "wand.and.stars")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                    .controlSize(.small)
                    .disabled(isCheckingConnection)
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
                    .fill(viewModel.hasSavedActiveAPIKey ? (viewModel.isKeychainAccessDenied ? Color.orange : Color.green) : Color.secondary.opacity(0.5))
                    .frame(width: 6, height: 6)
                Text("Explain: \(viewModel.activeSettingsFooterSummary)")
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
}

private struct ProviderSidebarRow: View {
    let preset: AIProviderPreset
    let isSelected: Bool
    let isActive: Bool
    let hasSavedKey: Bool
    let hasActiveKey: Bool
    let isKeychainLocked: Bool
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
                    .truncationMode(.tail)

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
        if isActive && hasActiveKey && isKeychainLocked {
            Image(systemName: "key.fill")
                .font(.caption2)
                .foregroundStyle(Color.orange)
                .accessibilityLabel("Active, Keychain locked")
        } else if isActive && hasActiveKey {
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
                .foregroundStyle(isKeychainLocked ? Color.orange.opacity(0.85) : Color.secondary)
                .accessibilityLabel(isKeychainLocked ? "Key saved, Keychain locked" : "Key saved")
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

private struct ModelPickerPopover: View {
    let recommendedModels: [AIRecommendedModel]
    let discoveredModels: [String]
    let fetchedAt: Date?
    let selectedModel: String
    let canSync: Bool
    let isFetching: Bool
    let onRefresh: () -> Void
    let onSelect: (String) -> Void

    @State private var filterText = ""

    private var trimmedQuery: String {
        filterText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredRecommended: [AIRecommendedModel] {
        guard !trimmedQuery.isEmpty else {
            return recommendedModels
        }
        return recommendedModels.filter {
            $0.id.localizedCaseInsensitiveContains(trimmedQuery)
                || ($0.label?.localizedCaseInsensitiveContains(trimmedQuery) == true)
        }
    }

    private var filteredDiscovered: [String] {
        let recommendedSet = Set(recommendedModels.map(\.id))
        let extra = discoveredModels.filter { !recommendedSet.contains($0) }
        guard !trimmedQuery.isEmpty else {
            return extra
        }
        return extra.filter { $0.localizedCaseInsensitiveContains(trimmedQuery) }
    }

    private var trimmedSelectedModel: String {
        selectedModel.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Filter models...", text: $filterText)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if !filteredRecommended.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("官方推荐")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 6)

                            ForEach(filteredRecommended) { rec in
                                modelRow(id: rec.id, badge: rec.label)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("账号可用模型")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)

                            if let fetchedAt {
                                Text("· \(fetchedAt, style: .relative)")
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 4)

                            Button {
                                onRefresh()
                            } label: {
                                if isFetching {
                                    ProgressView()
                                        .controlSize(.mini)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.caption2.weight(.semibold))
                                }
                            }
                            .buttonStyle(.borderless)
                            .disabled(!canSync || isFetching)
                            .help("Sync models")
                        }
                        .padding(.horizontal, 6)

                        if filteredDiscovered.isEmpty {
                            if discoveredModels.isEmpty {
                                HStack(spacing: 8) {
                                    Text(canSync ? "点击右侧 Sync 同步账号模型" : "填写 API Key 后可同步列表")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    if canSync {
                                        Button("Sync") {
                                            onRefresh()
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                        .disabled(isFetching)
                                    }
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                            } else if !trimmedQuery.isEmpty && filteredRecommended.isEmpty {
                                Text("无匹配模型")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 6)
                            }
                        } else {
                            ForEach(filteredDiscovered, id: \.self) { modelID in
                                modelRow(id: modelID, badge: nil)
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 240)
        }
        .padding(10)
        .frame(width: 310)
    }

    private func modelRow(id: String, badge: String?) -> some View {
        let isCurrent = id == trimmedSelectedModel
        return Button {
            onSelect(id)
        } label: {
            HStack(spacing: 6) {
                Text(id)
                    .font(.caption.weight(isCurrent ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                if let badge, !badge.isEmpty {
                    Text(badge)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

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
