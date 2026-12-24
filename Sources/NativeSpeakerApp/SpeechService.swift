import AVFoundation
import Foundation
import NativeSpeakerCore

enum SpeechPlaybackResult: Equatable, Sendable {
    case online(engine: SpeechEngineKind, model: String, voice: String, latencyMilliseconds: Int?, fromCache: Bool)
    case offlineFallback(engine: SpeechEngineKind, offlineVoiceName: String, reason: String)
    case offline(voiceName: String)
}

@MainActor
final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    struct OfflineVoiceQualityInfo: Equatable {
        let voiceName: String
        let qualityLabel: String
        let isCompactOnly: Bool
    }

    @Published private(set) var activeSpeechID: String?
    @Published private(set) var loadingSpeechID: String?
    @Published private(set) var isSpeaking = false
    @Published private(set) var lastPlaybackResult: SpeechPlaybackResult?

    private let synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?
    private var activeUtteranceToken: ObjectIdentifier?
    private var activePlayerToken: ObjectIdentifier?
    private var playbackGeneration = UUID()
    private var activeFetchTask: Task<Void, Never>?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    static func hasCachedOnlineClip(
        text: String,
        preferences: ReaderPreferences,
        cache: SpeechAudioCache,
        emotionHint: String? = nil
    ) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, preferences.speechEngine.isOnline else {
            return false
        }
        let request = SpeechSynthesisRequest(
            text: trimmed,
            engine: preferences.speechEngine,
            style: preferences.speechStyle,
            accent: preferences.speechAccent,
            rate: preferences.speechRate,
            customConfiguration: preferences.speechCustomConfiguration,
            emotionHint: emotionHint,
            modelID: preferences.selectedSpeechModelID(for: preferences.speechEngine),
            voiceID: preferences.selectedVoiceID(for: preferences.speechEngine)
        )
        let resolved = OnlineSpeechSynthesisClient.resolvedModelAndVoice(for: request)
        let cacheKey = SpeechAudioCache.cacheKey(
            engine: request.engine,
            style: request.style,
            accent: request.accent,
            rate: request.rate,
            model: resolved.model,
            voice: resolved.voice,
            text: trimmed,
            emotionHint: emotionHint
        )
        let expectsClientPlaybackRate = (request.engine != .openAI && request.engine != .custom)
        return cache.cachedClip(forKey: cacheKey, appliesClientPlaybackRate: expectsClientPlaybackRate) != nil
    }

    func toggleSpeak(
        text: String,
        id: String,
        preferences: ReaderPreferences,
        apiKey: String?,
        cache: SpeechAudioCache,
        client: any SpeechSynthesisClient,
        emotionHint: String? = nil,
        onCacheUpdated: (() -> Void)? = nil,
        onFallbackNotice: ((String) -> Void)? = nil
    ) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stop()
            return
        }

        if (isSpeaking && activeSpeechID == id) || loadingSpeechID == id {
            stop()
            return
        }

        guard preferences.speechEngine.isOnline else {
            stop()
            let voiceName = speakOffline(
                text: trimmed,
                id: id,
                accent: preferences.speechAccent,
                rate: preferences.speechRate
            )
            lastPlaybackResult = .offline(voiceName: voiceName)
            return
        }

        let request = SpeechSynthesisRequest(
            text: trimmed,
            engine: preferences.speechEngine,
            style: preferences.speechStyle,
            accent: preferences.speechAccent,
            rate: preferences.speechRate,
            customConfiguration: preferences.speechCustomConfiguration,
            emotionHint: emotionHint,
            modelID: preferences.selectedSpeechModelID(for: preferences.speechEngine),
            voiceID: preferences.selectedVoiceID(for: preferences.speechEngine)
        )
        let resolved = OnlineSpeechSynthesisClient.resolvedModelAndVoice(for: request)
        let cacheKey = SpeechAudioCache.cacheKey(
            engine: request.engine,
            style: request.style,
            accent: request.accent,
            rate: request.rate,
            model: resolved.model,
            voice: resolved.voice,
            text: trimmed,
            emotionHint: emotionHint
        )

        let expectsClientPlaybackRate = (request.engine != .openAI && request.engine != .custom)
        if let cached = cache.cachedClip(forKey: cacheKey, appliesClientPlaybackRate: expectsClientPlaybackRate) {
            stop()
            playAudioClip(
                cached,
                id: id,
                rate: preferences.speechRate,
                fallbackText: trimmed,
                accent: preferences.speechAccent,
                onlineEngine: request.engine,
                onlineModel: resolved.model,
                onlineVoice: resolved.voice,
                latencyMilliseconds: nil,
                fromCache: true,
                onFallbackNotice: onFallbackNotice
            )
            return
        }

        let trimmedKey = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmedKey.isEmpty else {
            stop()
            let voiceName = speakOffline(
                text: trimmed,
                id: id,
                accent: preferences.speechAccent,
                rate: preferences.speechRate
            )
            let reason = Self.fallbackReasonMessage(
                for: SpeechSynthesisError.missingAPIKey(preferences.speechEngine),
                engine: preferences.speechEngine,
                offlineVoiceName: voiceName
            )
            lastPlaybackResult = .offlineFallback(
                engine: preferences.speechEngine,
                offlineVoiceName: voiceName,
                reason: reason
            )
            onFallbackNotice?(reason)
            return
        }

        stop()
        let generation = UUID()
        playbackGeneration = generation
        loadingSpeechID = id

        activeFetchTask = Task { [weak self] in
            let startedAt = Date()
            do {
                let clip = try await client.synthesize(request, apiKey: trimmedKey)
                let latencyMilliseconds = max(1, Int((Date().timeIntervalSince(startedAt) * 1000).rounded()))
                guard let self, !Task.isCancelled, self.playbackGeneration == generation else {
                    return
                }
                _ = try? cache.store(clip, forKey: cacheKey)
                onCacheUpdated?()
                self.loadingSpeechID = nil
                self.activeFetchTask = nil
                self.playAudioClip(
                    clip,
                    id: id,
                    rate: preferences.speechRate,
                    fallbackText: trimmed,
                    accent: preferences.speechAccent,
                    onlineEngine: request.engine,
                    onlineModel: resolved.model,
                    onlineVoice: resolved.voice,
                    latencyMilliseconds: latencyMilliseconds,
                    fromCache: false,
                    onFallbackNotice: onFallbackNotice
                )
            } catch {
                guard let self else {
                    return
                }
                if error is CancellationError || Task.isCancelled || self.playbackGeneration != generation {
                    return
                }
                self.loadingSpeechID = nil
                self.activeFetchTask = nil
                let voiceName = self.speakOffline(
                    text: trimmed,
                    id: id,
                    accent: preferences.speechAccent,
                    rate: preferences.speechRate
                )
                let reason = Self.fallbackReasonMessage(
                    for: error,
                    engine: preferences.speechEngine,
                    offlineVoiceName: voiceName
                )
                self.lastPlaybackResult = .offlineFallback(
                    engine: preferences.speechEngine,
                    offlineVoiceName: voiceName,
                    reason: reason
                )
                onFallbackNotice?(reason)
            }
        }
    }

    func clearLastPlaybackResult() {
        lastPlaybackResult = nil
    }

    func setLastPlaybackResultForPreview(_ result: SpeechPlaybackResult?) {
        lastPlaybackResult = result
    }

    func stop() {
        playbackGeneration = UUID()
        activeFetchTask?.cancel()
        activeFetchTask = nil
        loadingSpeechID = nil
        activeUtteranceToken = nil
        activePlayerToken = nil
        activeSpeechID = nil
        isSpeaking = false
        if let audioPlayer {
            audioPlayer.delegate = nil
            audioPlayer.stop()
            self.audioPlayer = nil
        }
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    @discardableResult
    private func speakOffline(text: String, id: String, accent: SpeechAccent, rate: SpeechRatePreset) -> String {
        let normalized = OfflineSpeechTextNormalizer.normalize(text)
        let spokenText = normalized.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? text : normalized
        let utterance = AVSpeechUtterance(string: spokenText)
        let voice = Self.bestVoice(for: accent)
        let voiceName = voice?.name ?? (accent == .uk ? "Daniel" : "Samantha")
        utterance.voice = voice
        utterance.rate = rate.avSpeechRate

        activePlayerToken = nil
        if let audioPlayer {
            audioPlayer.delegate = nil
            audioPlayer.stop()
            self.audioPlayer = nil
        }

        activeUtteranceToken = ObjectIdentifier(utterance)
        activeSpeechID = id
        isSpeaking = true

        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        synthesizer.speak(utterance)
        return voiceName
    }

    private func playAudioClip(
        _ clip: SynthesizedAudioClip,
        id: String,
        rate: SpeechRatePreset,
        fallbackText: String,
        accent: SpeechAccent,
        onlineEngine: SpeechEngineKind,
        onlineModel: String,
        onlineVoice: String,
        latencyMilliseconds: Int?,
        fromCache: Bool,
        onFallbackNotice: ((String) -> Void)?
    ) {
        activeUtteranceToken = nil
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        if let existingPlayer = audioPlayer {
            existingPlayer.delegate = nil
            existingPlayer.stop()
            audioPlayer = nil
        }

        do {
            let player = try AVAudioPlayer(data: clip.data)
            if clip.appliesClientPlaybackRate && rate != .normal {
                player.enableRate = true
                player.rate = rate.audioPlayerRate
            }
            player.delegate = self
            activePlayerToken = ObjectIdentifier(player)
            activeSpeechID = id
            isSpeaking = true
            audioPlayer = player

            guard player.prepareToPlay(), player.play() else {
                throw SpeechSynthesisError.invalidAudioResponse
            }
            lastPlaybackResult = .online(
                engine: onlineEngine,
                model: onlineModel,
                voice: onlineVoice,
                latencyMilliseconds: latencyMilliseconds,
                fromCache: fromCache
            )
        } catch {
            activePlayerToken = nil
            audioPlayer = nil
            activeSpeechID = nil
            isSpeaking = false
            let voiceName = speakOffline(text: fallbackText, id: id, accent: accent, rate: rate)
            let reason = "音频播放失败，已切换本地朗读（\(voiceName)）。"
            lastPlaybackResult = .offlineFallback(
                engine: onlineEngine,
                offlineVoiceName: voiceName,
                reason: reason
            )
            onFallbackNotice?(reason)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let token = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            self?.handleUtteranceEnded(token: token)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let token = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            self?.handleUtteranceEnded(token: token)
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let token = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            self?.handleAudioPlayerEnded(token: token)
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
        let token = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            self?.handleAudioPlayerEnded(token: token)
        }
    }

    private func handleUtteranceEnded(token: ObjectIdentifier) {
        guard activeUtteranceToken == token else {
            return
        }
        activeUtteranceToken = nil
        activeSpeechID = nil
        isSpeaking = false
    }

    private func handleAudioPlayerEnded(token: ObjectIdentifier) {
        guard activePlayerToken == token else {
            return
        }
        activePlayerToken = nil
        audioPlayer = nil
        activeSpeechID = nil
        isSpeaking = false
    }

    static func fallbackReasonMessage(
        for error: any Error,
        engine: SpeechEngineKind,
        offlineVoiceName: String
    ) -> String {
        if let speechError = error as? SpeechSynthesisError {
            switch speechError {
            case .missingAPIKey:
                return "未保存 \(engine.title) 语音 Key，已切换本地朗读（\(offlineVoiceName)）。"
            case .authenticationFailed:
                return "\(engine.title) Key 校验失败（401/403），已切换本地朗读（\(offlineVoiceName)）。"
            case .rateLimited:
                return "\(engine.title) 触发限流（429），已切换本地朗读（\(offlineVoiceName)）。"
            case .requestFailed(404, _):
                return "\(engine.title) 语音模型不可用（404），可换个 TTS 模型重试，已切换本地朗读（\(offlineVoiceName)）。"
            case .requestFailed(let statusCode, let detail):
                let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    return "\(engine.title) 请求失败（HTTP \(statusCode)），已切换本地朗读（\(offlineVoiceName)）。"
                }
                return "\(engine.title) 请求失败（HTTP \(statusCode)：\(trimmed)），已切换本地朗读（\(offlineVoiceName)）。"
            case .invalidConfiguration(let message):
                return "语音配置未填完整（\(message)），已切换本地朗读（\(offlineVoiceName)）。"
            case .networkFailure:
                return "\(engine.title) 连接超时或网络异常，已切换本地朗读（\(offlineVoiceName)）。"
            case .invalidAudioResponse:
                return "\(engine.title) 返回音频无法解析，已切换本地朗读（\(offlineVoiceName)）。"
            case .emptyText, .offlineEngineSelected:
                return "\(engine.title) 暂不可用，已切换本地朗读（\(offlineVoiceName)）。"
            }
        }
        return "\(engine.title) 语音暂不可用，已切换本地朗读（\(offlineVoiceName)）。"
    }

    static func installedOfflineVoiceQuality(for accent: SpeechAccent) -> OfflineVoiceQualityInfo {
        let voice = bestVoice(for: accent)
        let voiceName = voice?.name ?? (accent == .uk ? "Daniel" : "Samantha")
        guard let quality = voice?.quality else {
            return OfflineVoiceQualityInfo(voiceName: voiceName, qualityLabel: "Compact", isCompactOnly: true)
        }
        switch quality {
        case .premium:
            return OfflineVoiceQualityInfo(voiceName: voiceName, qualityLabel: "Premium", isCompactOnly: false)
        case .enhanced:
            return OfflineVoiceQualityInfo(voiceName: voiceName, qualityLabel: "Enhanced", isCompactOnly: false)
        default:
            return OfflineVoiceQualityInfo(voiceName: voiceName, qualityLabel: "Compact", isCompactOnly: true)
        }
    }

    static func bestVoice(for accent: SpeechAccent) -> AVSpeechSynthesisVoice? {
        let target = accent.languageCode.lowercased()
        let naturalHighQualityVoices = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            guard voice.language.lowercased() == target else {
                return false
            }
            guard !voice.identifier.lowercased().hasPrefix("com.apple.eloquence.") else {
                return false
            }
            if #available(macOS 14.0, iOS 17.0, *) {
                if voice.voiceTraits.contains(.isNoveltyVoice) {
                    return false
                }
            }
            return voice.quality.rawValue > AVSpeechSynthesisVoiceQuality.default.rawValue
        }
        if let best = naturalHighQualityVoices.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            return best
        }
        return AVSpeechSynthesisVoice(language: accent.languageCode)
    }
}
