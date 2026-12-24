import NativeSpeakerCore
import SwiftUI

struct SettingsVoiceTab: View {
    @ObservedObject var viewModel: ReaderViewModel
    let onStopSample: () -> Void

    private var engine: SpeechEngineKind {
        viewModel.readerPreferences.speechEngine
    }

    private var speechModelOptions: [SpeechModelOption] {
        viewModel.availableSpeechModels(for: engine)
    }

    private var speechVoiceOptions: [SpeechVoiceOption] {
        var options = SpeechVoiceOption.catalog(for: engine)
        if let selectedID = viewModel.readerPreferences.selectedVoiceID(for: engine),
           !options.isEmpty,
           !options.contains(where: { $0.id == selectedID }) {
            options.append(
                SpeechVoiceOption(
                    id: selectedID,
                    name: selectedID,
                    genderLabel: "自定义",
                    toneDescription: "当前配置"
                )
            )
        }
        return options
    }

    private var speechModelBinding: Binding<String> {
        Binding(
            get: {
                switch engine {
                case .gemini:
                    return viewModel.readerPreferences.geminiSpeechModelID
                case .openAI:
                    return viewModel.readerPreferences.openAISpeechModelID
                case .systemOffline, .xaiGrok, .custom:
                    return ""
                }
            },
            set: { newValue in
                switch engine {
                case .gemini:
                    viewModel.readerPreferences.geminiSpeechModelID = newValue
                case .openAI:
                    viewModel.readerPreferences.openAISpeechModelID = newValue
                case .systemOffline, .xaiGrok, .custom:
                    break
                }
                onStopSample()
            }
        )
    }

    private var speechVoiceBinding: Binding<String> {
        Binding(
            get: {
                switch engine {
                case .gemini:
                    return viewModel.readerPreferences.geminiVoiceID
                case .openAI:
                    return viewModel.readerPreferences.openAIVoiceID
                case .xaiGrok:
                    return viewModel.readerPreferences.xaiVoiceID
                case .systemOffline, .custom:
                    return ""
                }
            },
            set: { newValue in
                switch engine {
                case .gemini:
                    viewModel.readerPreferences.geminiVoiceID = newValue
                case .openAI:
                    viewModel.readerPreferences.openAIVoiceID = newValue
                case .xaiGrok:
                    viewModel.readerPreferences.xaiVoiceID = newValue
                case .systemOffline, .custom:
                    break
                }
                onStopSample()
            }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "waveform")
                        .font(.caption)
                        .foregroundStyle(.teal)
                    Text("朗读独立于精讲 · 当前精讲：\(viewModel.activeSettingsFooterSummary)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .padding(.horizontal, 4)

                SettingsCard {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .center, spacing: 12) {
                            Text("Voice Engine")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Picker("Voice Engine", selection: $viewModel.readerPreferences.speechEngine) {
                                ForEach(SpeechEngineKind.allCases) { item in
                                    Text(item.title).tag(item)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .fixedSize()
                            .onChange(of: viewModel.readerPreferences.speechEngine) { _, _ in
                                onStopSample()
                            }
                        }

                        Text(engine.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        if !engine.isOnline {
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
                                Text("可在系统辅助功能下载增强人声")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                            }
                        } else {
                            Divider()

                            if !speechModelOptions.isEmpty {
                                HStack(alignment: .center, spacing: 12) {
                                    Text("TTS Model")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Picker("TTS Model", selection: speechModelBinding) {
                                        ForEach(speechModelOptions) { option in
                                            Text(option.title).tag(option.id)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .fixedSize()
                                }
                            }

                            if !speechVoiceOptions.isEmpty {
                                HStack(alignment: .center, spacing: 12) {
                                    Text("Voice")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Picker("Voice", selection: speechVoiceBinding) {
                                        ForEach(speechVoiceOptions) { option in
                                            Text(option.displayTitle).tag(option.id)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .fixedSize()
                                }
                            }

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
                                    onStopSample()
                                }
                            }

                            if viewModel.isKeychainAccessDenied {
                                KeychainLockedBanner(
                                    actionTitle: "重新授权解锁",
                                    isAuthorizing: viewModel.isAuthorizingKeychain
                                ) {
                                    viewModel.authorizeKeychainAccess(resumePendingExplain: false)
                                }
                            }

                            SpeechAPIKeyBlock(viewModel: viewModel)

                            if engine == .custom {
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
                    VStack(alignment: .leading, spacing: 9) {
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
                                    onStopSample()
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
                                    onStopSample()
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
                                   engine.isOnline,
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

                        if let playbackResult = viewModel.speechService.lastPlaybackResult {
                            playbackStatusStrip(for: playbackResult)
                        }
                    }
                }
            }
            .frame(maxWidth: 580)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func playbackStatusStrip(for result: SpeechPlaybackResult) -> some View {
        switch result {
        case .online(let engine, let model, let voice, let latencyMs, let fromCache):
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)

                Text("\(engine.title) · \(model) · \(voice)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer(minLength: 4)

                if fromCache {
                    Text("缓存命中")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if let latencyMs {
                    Text("\(latencyMs) ms")
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.green.opacity(0.28), lineWidth: 0.5)
            }

        case .offlineFallback(_, _, let reason):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .padding(.top, 1)

                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.orange.opacity(0.32), lineWidth: 0.5)
            }

        case .offline(let voiceName):
            HStack(spacing: 8) {
                Image(systemName: "speaker.wave.2")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("本地离线朗读 · \(voiceName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
        }
    }
}

private struct SpeechAPIKeyBlock: View {
    @ObservedObject var viewModel: ReaderViewModel

    private var engine: SpeechEngineKind {
        viewModel.readerPreferences.speechEngine
    }

    private var statusTitle: String {
        if viewModel.hasSavedDedicatedSpeechAPIKey {
            return "已保存独立 \(engine.title) 语音 Key"
        }
        if (engine == .openAI || engine == .gemini) && viewModel.isUsingSharedProviderSpeechKey {
            return "已共用 Models 中的 \(engine.title) Key（精讲切其他厂商仍可用）"
        }
        return "未保存 \(engine.title) 语音 Key"
    }

    private var hasEffectiveKey: Bool {
        viewModel.hasSavedDedicatedSpeechAPIKey
            || ((engine == .openAI || engine == .gemini) && viewModel.isUsingSharedProviderSpeechKey)
    }

    private var speechKeyFieldPrompt: String {
        if viewModel.hasSavedDedicatedSpeechAPIKey {
            return "Paste a new speech key to replace"
        }
        if (engine == .openAI || engine == .gemini) && viewModel.isUsingSharedProviderSpeechKey {
            return "Optional: paste a dedicated \(engine.title) speech key"
        }
        return "Paste \(engine.title) speech API key"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: hasEffectiveKey ? (viewModel.isKeychainAccessDenied ? "lock.shield.fill" : "key.fill") : "key.slash")
                    .foregroundStyle(hasEffectiveKey ? (viewModel.isKeychainAccessDenied ? .orange : .green) : .secondary)
                    .frame(width: 18)

                Text(statusTitle)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.tail)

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
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            HStack(spacing: 8) {
                SecureField(
                    "",
                    text: $viewModel.speechAPIKeyDraft,
                    prompt: Text(speechKeyFieldPrompt)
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
                Text("Google AI Studio 含免费朗读额度")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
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
