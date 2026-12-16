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
    @ObservedObject var viewModel: ReaderViewModel
    var initialTab: SettingsTab = .models
    var manageSessionLifecycle: Bool = true
    var onCheckForUpdates: () -> Void = {}
    private let initialShowingAdvanced: Bool?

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
        self.initialShowingAdvanced = nil
        self._activeTab = State(initialValue: initialTab)
    }

    init(
        viewModel: ReaderViewModel,
        initialTab: SettingsTab = .models,
        initialShowingAdvanced: Bool,
        manageSessionLifecycle: Bool = true,
        onCheckForUpdates: @escaping () -> Void = {}
    ) {
        self.viewModel = viewModel
        self.initialTab = initialTab
        self.manageSessionLifecycle = manageSessionLifecycle
        self.onCheckForUpdates = onCheckForUpdates
        self.initialShowingAdvanced = initialShowingAdvanced
        self._activeTab = State(initialValue: initialTab)
        self._showingAdvanced = State(initialValue: initialShowingAdvanced)
    }

    var body: some View {
        VStack(spacing: 0) {
            topTabBar
            Divider()

            Group {
                switch activeTab {
                case .models:
                    SettingsModelsTab(
                        viewModel: viewModel,
                        showingAdvanced: $showingAdvanced,
                        showDraftKeyPlaintext: $showDraftKeyPlaintext,
                        showingModelsPopover: $showingModelsPopover
                    )
                case .voice:
                    SettingsVoiceTab(
                        viewModel: viewModel,
                        onStopSample: stopSettingsSample
                    )
                case .general:
                    SettingsGeneralTab(
                        viewModel: viewModel,
                        onCheckForUpdates: onCheckForUpdates,
                        onDismiss: { dismiss() }
                    )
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
            showingAdvanced = initialShowingAdvanced ?? selectedPreset.requiresManualConnectionDetails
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

    private func stopSettingsSample() {
        if viewModel.speechService.activeSpeechID == "settings-sample"
            || viewModel.speechService.loadingSpeechID == "settings-sample" {
            viewModel.stopSpeech()
        }
    }

    private var selectedPreset: AIProviderPreset {
        AIProviderPreset.preset(id: viewModel.selectedProviderPresetID)
            ?? AIProviderPreset.matchingPreset(for: viewModel.providerConfigurationDraft)
    }
}
