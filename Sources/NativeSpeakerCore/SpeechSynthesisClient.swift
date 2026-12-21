import Foundation

public struct SpeechSynthesisRequest: Equatable, Sendable {
    public var text: String
    public var engine: SpeechEngineKind
    public var style: SpeechStylePreset
    public var accent: SpeechAccent
    public var rate: SpeechRatePreset
    public var customConfiguration: SpeechCustomConfiguration
    public var emotionHint: String?
    public var modelID: String?
    public var voiceID: String?

    public init(
        text: String,
        engine: SpeechEngineKind,
        style: SpeechStylePreset = .conversational,
        accent: SpeechAccent = .us,
        rate: SpeechRatePreset = .normal,
        customConfiguration: SpeechCustomConfiguration = .default,
        emotionHint: String? = nil,
        modelID: String? = nil,
        voiceID: String? = nil
    ) {
        self.text = text
        self.engine = engine
        self.style = style
        self.accent = accent
        self.rate = rate
        self.customConfiguration = customConfiguration.normalized
        self.emotionHint = emotionHint
        self.modelID = modelID
        self.voiceID = voiceID
    }
}

public struct SynthesizedAudioClip: Equatable, Sendable {
    public var data: Data
    public var fileExtension: String
    public var appliesClientPlaybackRate: Bool

    public init(data: Data, fileExtension: String, appliesClientPlaybackRate: Bool = true) {
        self.data = data
        self.fileExtension = fileExtension
        self.appliesClientPlaybackRate = appliesClientPlaybackRate
    }
}

public enum SpeechSynthesisError: Error, LocalizedError, Equatable, Sendable {
    case emptyText
    case offlineEngineSelected
    case missingAPIKey(SpeechEngineKind)
    case invalidConfiguration(String)
    case authenticationFailed(SpeechEngineKind)
    case rateLimited(SpeechEngineKind)
    case requestFailed(Int, String)
    case invalidAudioResponse
    case networkFailure(String)

    public var errorDescription: String? {
        switch self {
        case .emptyText:
            "Select or enter non-empty English text to pronounce."
        case .offlineEngineSelected:
            "System Offline uses local macOS voices."
        case .missingAPIKey(let engine):
            "No \(engine.title) speech API key saved."
        case .invalidConfiguration(let message):
            message
        case .authenticationFailed(let engine):
            "\(engine.title) rejected the saved speech API key."
        case .rateLimited(let engine):
            "\(engine.title) speech rate limit reached."
        case .requestFailed(let statusCode, let message):
            "Speech request failed (\(statusCode)): \(message)"
        case .invalidAudioResponse:
            "Speech provider returned empty or unreadable audio."
        case .networkFailure(let message):
            "Speech network request failed: \(message)"
        }
    }
}

public enum WAVEncoder {
    public static func wrapPCM16Mono(_ pcmData: Data, sampleRate: Int = 24_000) -> Data {
        let clampedRate = UInt32(max(8_000, sampleRate))
        let byteRate = clampedRate * 2
        let blockAlign: UInt16 = 2
        let bitsPerSample: UInt16 = 16
        let dataSize = UInt32(pcmData.count)
        let riffSize = UInt32(36) + dataSize

        var wav = Data(capacity: 44 + pcmData.count)
        wav.append(contentsOf: Array("RIFF".utf8))
        wav.appendLittleEndian(riffSize)
        wav.append(contentsOf: Array("WAVE".utf8))
        wav.append(contentsOf: Array("fmt ".utf8))
        wav.appendLittleEndian(UInt32(16))
        wav.appendLittleEndian(UInt16(1))
        wav.appendLittleEndian(UInt16(1))
        wav.appendLittleEndian(clampedRate)
        wav.appendLittleEndian(byteRate)
        wav.appendLittleEndian(blockAlign)
        wav.appendLittleEndian(bitsPerSample)
        wav.append(contentsOf: Array("data".utf8))
        wav.appendLittleEndian(dataSize)
        wav.append(pcmData)
        return wav
    }
}

public protocol SpeechSynthesisClient: Sendable {
    func synthesize(_ request: SpeechSynthesisRequest, apiKey: String) async throws -> SynthesizedAudioClip
}

public struct OnlineSpeechSynthesisClient: SpeechSynthesisClient {
    public static let defaultTimeoutInterval: TimeInterval = 15

    private let session: URLSession
    private let timeoutInterval: TimeInterval

    public init(session: URLSession = .shared, timeoutInterval: TimeInterval = defaultTimeoutInterval) {
        self.session = session
        self.timeoutInterval = timeoutInterval
    }

    public static func resolvedModelAndVoice(for request: SpeechSynthesisRequest) -> (model: String, voice: String) {
        func nonEmpty(_ value: String?) -> String? {
            guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
                return nil
            }
            return trimmed
        }

        switch request.engine {
        case .systemOffline:
            return ("system-offline", request.accent.languageCode)
        case .gemini:
            return (
                nonEmpty(request.modelID) ?? SpeechModelOption.defaultGeminiModelID,
                nonEmpty(request.voiceID) ?? "Kore"
            )
        case .xaiGrok:
            return (
                "xai-tts",
                nonEmpty(request.voiceID) ?? "ara"
            )
        case .openAI:
            return (
                nonEmpty(request.modelID) ?? SpeechModelOption.defaultOpenAIModelID,
                nonEmpty(request.voiceID) ?? "coral"
            )
        case .custom:
            let custom = request.customConfiguration.normalized
            return (custom.model, custom.voice)
        }
    }

    public func synthesize(_ request: SpeechSynthesisRequest, apiKey: String) async throws -> SynthesizedAudioClip {
        let trimmedText = request.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            throw SpeechSynthesisError.emptyText
        }
        guard request.engine.isOnline else {
            throw SpeechSynthesisError.offlineEngineSelected
        }
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw SpeechSynthesisError.missingAPIKey(request.engine)
        }

        switch request.engine {
        case .systemOffline:
            throw SpeechSynthesisError.offlineEngineSelected
        case .gemini:
            return try await synthesizeGemini(request, text: trimmedText, apiKey: trimmedKey)
        case .xaiGrok:
            return try await synthesizeXAIGrok(request, text: trimmedText, apiKey: trimmedKey)
        case .openAI:
            let resolved = Self.resolvedModelAndVoice(for: request)
            return try await synthesizeOpenAICompatible(
                request,
                text: trimmedText,
                apiKey: trimmedKey,
                endpointURL: URL(string: "https://api.openai.com/v1/audio/speech")!,
                model: resolved.model,
                voice: resolved.voice
            )
        case .custom:
            let custom = request.customConfiguration.normalized
            let endpointURL = try resolveCustomEndpointURL(baseURL: custom.baseURL)
            guard !custom.model.isEmpty else {
                throw SpeechSynthesisError.invalidConfiguration("Add a speech model name for the Custom speech endpoint.")
            }
            guard !custom.voice.isEmpty else {
                throw SpeechSynthesisError.invalidConfiguration("Add a voice name for the Custom speech endpoint.")
            }
            return try await synthesizeOpenAICompatible(
                request,
                text: trimmedText,
                apiKey: trimmedKey,
                endpointURL: endpointURL,
                model: custom.model,
                voice: custom.voice
            )
        }
    }

    private func synthesizeGemini(
        _ request: SpeechSynthesisRequest,
        text: String,
        apiKey: String
    ) async throws -> SynthesizedAudioClip {
        let resolved = Self.resolvedModelAndVoice(for: request)
        var cleanModel = resolved.model.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanModel.lowercased().hasPrefix("models/") {
            cleanModel = String(cleanModel.dropFirst("models/".count))
        }
        var allowedPathSegment = CharacterSet.urlPathAllowed
        allowedPathSegment.remove(charactersIn: "/:?#")
        guard !cleanModel.isEmpty,
              !cleanModel.contains("/"),
              !cleanModel.contains("?"),
              !cleanModel.contains("#"),
              let encodedModel = cleanModel.addingPercentEncoding(withAllowedCharacters: allowedPathSegment),
              let endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(encodedModel):generateContent") else {
            throw SpeechSynthesisError.invalidConfiguration("Add a valid Gemini TTS model ID.")
        }
        let voiceName = resolved.voice

        var directives = [
            "\(request.accent.title) accent",
            "\(request.style.promptGuidance) tone"
        ]
        if let hint = request.emotionHint?.trimmingCharacters(in: .whitespacesAndNewlines), !hint.isEmpty {
            directives.append(hint)
        }
        let styleDirective = directives.joined(separator: ", ")
        let supportsSpeechMetadata = !cleanModel.lowercased().contains("2.5")

        let data: Data
        do {
            let primaryRequest = try makeGeminiURLRequest(
                endpoint: endpoint,
                apiKey: apiKey,
                text: text,
                voiceName: voiceName,
                styleDirective: supportsSpeechMetadata ? styleDirective : nil
            )
            data = try await executeRequest(primaryRequest, engine: .gemini)
        } catch SpeechSynthesisError.requestFailed(400, let message)
            where supportsSpeechMetadata && Self.isSpeechMetadataRejection(message) {
            let fallbackRequest = try makeGeminiURLRequest(
                endpoint: endpoint,
                apiKey: apiKey,
                text: text,
                voiceName: voiceName,
                styleDirective: nil
            )
            data = try await executeRequest(fallbackRequest, engine: .gemini)
        }
        guard let response = try? JSONDecoder().decode(GeminiTTSResponse.self, from: data),
              let inlineData = response.candidates?.first?.content?.parts?.compactMap(\.inlineData).first,
              let rawAudio = Data(base64Encoded: inlineData.data, options: [.ignoreUnknownCharacters]),
              !rawAudio.isEmpty else {
            throw SpeechSynthesisError.invalidAudioResponse
        }

        let mime = (inlineData.mimeType ?? "").lowercased()
        if mime.contains("mpeg") || mime.contains("mp3") {
            return SynthesizedAudioClip(data: rawAudio, fileExtension: "mp3", appliesClientPlaybackRate: true)
        }
        if mime.contains("wav") {
            return SynthesizedAudioClip(data: rawAudio, fileExtension: "wav", appliesClientPlaybackRate: true)
        }

        let sampleRate = parseSampleRate(fromMimeType: mime) ?? 24_000
        let wavData = WAVEncoder.wrapPCM16Mono(rawAudio, sampleRate: sampleRate)
        return SynthesizedAudioClip(data: wavData, fileExtension: "wav", appliesClientPlaybackRate: true)
    }

    private func makeGeminiURLRequest(
        endpoint: URL,
        apiKey: String,
        text: String,
        voiceName: String,
        styleDirective: String?
    ) throws -> URLRequest {
        let metadata = styleDirective.map { GeminiSpeechMetadata(style: $0) }
        let payload = GeminiTTSRequest(
            contents: [GeminiContent(role: "user", parts: [GeminiTextPart(text: text, speechMetadata: metadata)])],
            generationConfig: GeminiGenerationConfig(
                responseModalities: ["AUDIO"],
                speechConfig: GeminiSpeechConfig(
                    voiceConfig: GeminiVoiceConfig(
                        prebuiltVoiceConfig: GeminiPrebuiltVoiceConfig(voiceName: voiceName)
                    )
                )
            )
        )

        var urlRequest = URLRequest(url: endpoint, timeoutInterval: timeoutInterval)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(payload)
        return urlRequest
    }

    internal static func isSpeechMetadataRejection(_ message: String) -> Bool {
        let lowered = message.lowercased()
        return lowered.contains("speechmetadata")
            || lowered.contains("speech_metadata")
            || lowered.contains("unknown name")
            || lowered.contains("invalid json payload")
    }

    private func synthesizeXAIGrok(
        _ request: SpeechSynthesisRequest,
        text: String,
        apiKey: String
    ) async throws -> SynthesizedAudioClip {
        let endpoint = URL(string: "https://api.x.ai/v1/tts")!
        let voiceID = Self.resolvedModelAndVoice(for: request).voice
        let payload = XAIGrokTTSRequest(
            text: text,
            voice_id: voiceID,
            language: request.accent.languageCode
        )

        var urlRequest = URLRequest(url: endpoint, timeoutInterval: timeoutInterval)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(payload)

        let data = try await executeRequest(urlRequest, engine: .xaiGrok)
        guard !data.isEmpty else {
            throw SpeechSynthesisError.invalidAudioResponse
        }
        return SynthesizedAudioClip(data: data, fileExtension: "mp3", appliesClientPlaybackRate: true)
    }

    private func synthesizeOpenAICompatible(
        _ request: SpeechSynthesisRequest,
        text: String,
        apiKey: String,
        endpointURL: URL,
        model: String,
        voice: String
    ) async throws -> SynthesizedAudioClip {
        let includeInstructions = model.lowercased().contains("gpt-4o")
        let instructions: String?
        if includeInstructions {
            var parts = [
                "Speak in a \(request.accent.title) accent with a \(request.style.promptGuidance) delivery."
            ]
            if let hint = request.emotionHint?.trimmingCharacters(in: .whitespacesAndNewlines), !hint.isEmpty {
                parts.append("Context nuance: \(hint).")
            }
            instructions = parts.joined(separator: " ")
        } else {
            instructions = nil
        }

        let payload = OpenAISpeechRequest(
            model: model,
            input: text,
            voice: voice,
            response_format: "mp3",
            speed: Double(request.rate.audioPlayerRate),
            instructions: instructions
        )

        var urlRequest = URLRequest(url: endpointURL, timeoutInterval: timeoutInterval)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(payload)

        let data = try await executeRequest(urlRequest, engine: request.engine)
        guard !data.isEmpty else {
            throw SpeechSynthesisError.invalidAudioResponse
        }
        return SynthesizedAudioClip(data: data, fileExtension: "mp3", appliesClientPlaybackRate: false)
    }

    private func resolveCustomEndpointURL(baseURL: String) throws -> URL {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !trimmed.isEmpty else {
            throw SpeechSynthesisError.invalidConfiguration("Add a Base URL for the Custom speech endpoint.")
        }

        let endpointString = trimmed.hasSuffix("/audio/speech") ? trimmed : "\(trimmed)/audio/speech"
        guard let url = URL(string: endpointString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            throw SpeechSynthesisError.invalidConfiguration("Custom speech Base URL must be a valid http or https URL.")
        }
        return url
    }

    private func executeRequest(_ urlRequest: URLRequest, engine: SpeechEngineKind) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            throw SpeechSynthesisError.networkFailure(Self.redactSecrets(in: urlError.localizedDescription))
        } catch {
            throw SpeechSynthesisError.networkFailure(Self.redactSecrets(in: error.localizedDescription))
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SpeechSynthesisError.invalidAudioResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            switch httpResponse.statusCode {
            case 401, 403:
                throw SpeechSynthesisError.authenticationFailed(engine)
            case 429:
                throw SpeechSynthesisError.rateLimited(engine)
            default:
                let message = Self.safeErrorMessage(from: data)
                throw SpeechSynthesisError.requestFailed(httpResponse.statusCode, message)
            }
        }

        return data
    }

    private func parseSampleRate(fromMimeType mimeType: String) -> Int? {
        guard let range = mimeType.range(of: #"rate=(\d+)"#, options: .regularExpression) else {
            return nil
        }
        let match = mimeType[range].replacingOccurrences(of: "rate=", with: "")
        return Int(match)
    }

    private static func safeErrorMessage(from data: Data) -> String {
        let fallback = String(data: data, encoding: .utf8) ?? "No response body"
        let message: String
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = object["error"] as? [String: Any],
           let apiMessage = error["message"] as? String {
            message = apiMessage
        } else {
            message = fallback
        }
        return redactSecrets(in: message).prefix(300).description
    }

    private static func redactSecrets(in message: String) -> String {
        let patterns = [
            #"sk-[A-Za-z0-9_\-\*]{4,}"#,
            #"AIza[A-Za-z0-9_\-]{6,}"#,
            #"xai-[A-Za-z0-9_\-\*]{4,}"#
        ]
        var result = message
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else {
                continue
            }
            let range = NSRange(result.startIndex..<result.endIndex, in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "[redacted API key]")
        }
        return result
    }
}

private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { bytes in
            append(contentsOf: bytes)
        }
    }
}

private struct GeminiTTSRequest: Encodable {
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig
}

private struct GeminiContent: Encodable {
    let role: String
    let parts: [GeminiTextPart]
}

private struct GeminiSpeechMetadata: Encodable {
    let style: String
}

private struct GeminiTextPart: Encodable {
    let text: String
    let speechMetadata: GeminiSpeechMetadata?
}

private struct GeminiGenerationConfig: Encodable {
    let responseModalities: [String]
    let speechConfig: GeminiSpeechConfig
}

private struct GeminiSpeechConfig: Encodable {
    let voiceConfig: GeminiVoiceConfig
}

private struct GeminiVoiceConfig: Encodable {
    let prebuiltVoiceConfig: GeminiPrebuiltVoiceConfig
}

private struct GeminiPrebuiltVoiceConfig: Encodable {
    let voiceName: String
}

private struct GeminiTTSResponse: Decodable {
    let candidates: [Candidate]?

    struct Candidate: Decodable {
        let content: Content?
    }

    struct Content: Decodable {
        let parts: [Part]?
    }

    struct Part: Decodable {
        let inlineData: InlineData?
    }

    struct InlineData: Decodable {
        let mimeType: String?
        let data: String
    }
}

private struct XAIGrokTTSRequest: Encodable {
    let text: String
    let voice_id: String
    let language: String
}

private struct OpenAISpeechRequest: Encodable {
    let model: String
    let input: String
    let voice: String
    let response_format: String
    let speed: Double
    let instructions: String?
}
