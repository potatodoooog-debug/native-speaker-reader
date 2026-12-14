import AVFoundation
import Foundation
import NativeSpeakerCore

@MainActor
final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var activeSpeechID: String?
    @Published private(set) var isSpeaking = false

    private let synthesizer = AVSpeechSynthesizer()
    private var activeUtteranceToken: ObjectIdentifier?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func toggleSpeak(text: String, id: String, accent: SpeechAccent, rate: SpeechRatePreset) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stop()
            return
        }

        if isSpeaking && activeSpeechID == id {
            stop()
            return
        }

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = Self.bestVoice(for: accent)
        utterance.rate = rate.avSpeechRate

        activeUtteranceToken = ObjectIdentifier(utterance)
        activeSpeechID = id
        isSpeaking = true

        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        synthesizer.speak(utterance)
    }

    func stop() {
        activeUtteranceToken = nil
        activeSpeechID = nil
        isSpeaking = false
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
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

    private func handleUtteranceEnded(token: ObjectIdentifier) {
        guard activeUtteranceToken == token else {
            return
        }
        activeUtteranceToken = nil
        activeSpeechID = nil
        isSpeaking = false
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
