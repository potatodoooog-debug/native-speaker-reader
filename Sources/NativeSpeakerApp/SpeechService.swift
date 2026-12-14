import AVFoundation
import Foundation
import NativeSpeakerCore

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
            speakOffline(
                text: trimmed,
                id: id,
                accent: preferences.speechAccent,
                rate: preferences.speechRate
            )
            return
        }

        let request = SpeechSynthesisRequest(
            text: trimmed,
            engine: preferences.speechEngine,
            style: preferences.speechStyle,
            accent: preferences.speechAccent,
            rate: preferences.speechRate,
            customConfiguration: preferences.speechCustomConfiguration,
            emotionHint: emotionHint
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
                onFallbackNotice: onFallbackNotice
            )
            return
        }

        let trimmedKey = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmedKey.isEmpty else {
            stop()
            speakOffline(
                text: trimmed,
                id: id,
                accent: preferences.speechAccent,
                rate: preferences.speechRate
            )
            onFallbackNotice?("No \(preferences.speechEngine.title) speech key saved — played offline.")
            return
        }

        stop()
        let generation = UUID()
        playbackGeneration = generation
        loadingSpeechID = id

        activeFetchTask = Task { [weak self] in
            do {
                let clip = try await client.synthesize(request, apiKey: trimmedKey)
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
                self.speakOffline(
                    text: trimmed,
                    id: id,
                    accent: preferences.speechAccent,
                    rate: preferences.speechRate
                )
                onFallbackNotice?(Self.fallbackReasonMessage(for: error, engine: preferences.speechEngine))
            }
        }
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

    private func speakOffline(text: String, id: String, accent: SpeechAccent, rate: SpeechRatePreset) {
        let normalized = OfflineSpeechTextNormalizer.normalize(text)
        let spokenText = normalized.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? text : normalized
        let utterance = AVSpeechUtterance(string: spokenText)
        utterance.voice = Self.bestVoice(for: accent)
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
    }

    private func playAudioClip(
        _ clip: SynthesizedAudioClip,
        id: String,
        rate: SpeechRatePreset,
        fallbackText: String,
        accent: SpeechAccent,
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
        } catch {
            activePlayerToken = nil
            audioPlayer = nil
            activeSpeechID = nil
            isSpeaking = false
            speakOffline(text: fallbackText, id: id, accent: accent, rate: rate)
            onFallbackNotice?("Audio playback failed — played offline.")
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

    private static func fallbackReasonMessage(for error: any Error, engine: SpeechEngineKind) -> String {
        if let speechError = error as? SpeechSynthesisError {
            switch speechError {
            case .authenticationFailed:
                return "\(engine.title) speech key was rejected — played offline."
            case .rateLimited:
                return "\(engine.title) speech rate limit reached — played offline."
            case .missingAPIKey:
                return "No \(engine.title) speech key saved — played offline."
            case .invalidConfiguration(let message):
                return "\(message) Played offline."
            case .networkFailure:
                return "\(engine.title) speech unreachable — played offline."
            default:
                return "\(engine.title) speech unavailable — played offline."
            }
        }
        return "\(engine.title) speech unavailable — played offline."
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
