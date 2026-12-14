# R86 Expressive Neural Speech + Follow-up Q&A — Zero-Ambiguity Implementation Blueprint

- **Round**: R86 (`r86-expressive-speech-followup`)
- **App Version Target**: `0.44.0` build `44` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Visual Temperament**: Calm Private Study (`Apple Books × Things 3` + `frontend-craft` micro-interaction craft: zero layout shift on fixed-size loading buttons, whisper-quiet follow-up footer with focus-revealed quick-ask chips, borderless study annotations, permanently mounted hover-safe delete controls, `0.96` tactile press scale, Reduce Motion & Reduce Transparency fallbacks, crisp Light/Dark parity).
- **Goal**:
  1. **Expressive Neural Speech Engine (5 presets, decoupled from text Explain provider)**:
     - Keep `System Offline` (`AVSpeechSynthesizer`) as the free zero-setup default, upgraded with **Offline Interjection Anti-Spelling Normalization** (`ohhhh → oh`, `OHHHH → Oh`, `ummmm → um`, `noooo → no`, etc. — applied strictly before offline synthesis, never altering displayed text or online neural TTS input) plus installed voice quality detection (`Compact` vs `Enhanced/Premium`) in Settings.
     - Add 4 online neural TTS presets with per-engine Keychain isolation (`speech-api-key.<engineID>`):
       - **Gemini** (`gemini-2.5-flash-preview-tts`, Google AI Studio free tier supported, API key passed via `x-goog-api-key` header, 24kHz PCM wrapped into 44-byte RIFF/WAV in pure Swift).
       - **xAI Grok** (`https://api.x.ai/v1/tts`, Bearer token, returns MP3).
       - **OpenAI** (`gpt-4o-mini-tts`, returns MP3, automatically reuses saved `api-key.openai` text key if no dedicated speech key is saved).
       - **Custom** (OpenAI-compatible `/audio/speech` proxy with manual Base URL, Model, and Voice inside a disclosure group).
     - Add 3 curated user-facing tone styles (`Natural Conversation`, `Warm Storyteller`, `Crisp Coach`), pre-wire an optional `SpeechSynthesisRequest.emotionHint: String? = nil` seam for future story-emotion linkage, add **SHA-256 Disk LRU Audio Cache** (`SpeechCache/`, 50 MB / 200 clips cap + Settings cache clear), show calm fixed-size inline spinner while generating (tap again cancels), and **immediately fall back to offline speech + subtle bottom toast reason** on online failure (offline / 429 rate limit / invalid key).
  2. **Contextual Follow-up Q&A (`ExplanationNoteView` Study Annotations)**:
     - Quiet, zero-bloat footer at the bottom of `ExplanationNoteView` (below `自然表达提示`): when idle and empty, shows ONLY a single soft input bar (`Ask a follow-up...`).
     - Focusing the input smoothly expands 3 one-click Chinese quick-ask chips (`给两个生活例句`, `换更口语的说法`, `讲讲语气和潜台词`) with a `0.18s` macOS blur-collapse guard so clicking a chip never drops before firing.
     - Saved Q&A turns render as borderless editorial study annotations (muted `Q` badge + question + hover-fading permanently mounted delete button + readable Chinese body), persist backwards-compatibly in `LookupHistoryItem.followUps` (`decodeIfPresent`, leaving `ReadingDocument`'s 8-field `Library.json` schema untouched), and integrate automatically into `HistoryQuery` live search and `HistoryClipboardFormatter` note copy.
- **Out of Scope (Do NOT implement in R86)**:
  - Streaming SSE responses, Flashcard review mode, Markdown/Anki export, or persistent inline highlights / PDF annotations (reserved for R87).
  - Adding Gemini/Grok presets to the *text* Explain provider grid (keep existing 6 text presets unchanged).
  - Changing `ReadingDocument`'s 8-field `Library.json` schema, `KeychainStore` service (`"NativeSpeakerReader"`), `BUNDLE_ID`, or `Application Support` directory name.
  - Refreshing `Docs/dashboard.html` screenshots (leave `dashboard.html` untouched until after visual review).
  - Adding any third-party SwiftPM dependencies.

---

## 1. Exact File Change List

### New Files (`NativeSpeakerCore`)
1. `Sources/NativeSpeakerCore/SpeechAPIKeyStore.swift` — Per-engine Keychain isolation (`speech-api-key.<engineID>`) with safe OpenAI text-key fallback reuse (`effectiveKey(for:providerKeyStore:)`).
2. `Sources/NativeSpeakerCore/OfflineSpeechTextNormalizer.swift` — Conservative interjection & stretched-word normalizer invoked strictly for offline `AVSpeechSynthesizer`.
3. `Sources/NativeSpeakerCore/SpeechAudioCache.swift` — SHA-256 disk audio cache under `FileStore.speechCacheDirectory()` with automatic LRU eviction (`50 MB` / `200` items cap), `totalByteSize()`, and `clearAll()`.
4. `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift` — `SpeechSynthesisRequest` (with `emotionHint: String? = nil`), `SynthesizedAudioClip`, `SpeechSynthesisError`, pure-Swift `WAVEncoder.wrapPCM16Mono`, `SpeechSynthesisClient` protocol, and `OnlineSpeechSynthesisClient` (Gemini, xAI Grok, OpenAI, Custom).

### Modified Code Files
5. `Sources/NativeSpeakerCore/KeychainStore.swift` — Add `NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID:)`.
6. `Sources/NativeSpeakerCore/FileStore.swift` — Add `speechCacheDirectory() throws -> URL`.
7. `Sources/NativeSpeakerCore/ReaderPreferences.swift` — Add `SpeechEngineKind`, `SpeechStylePreset`, `SpeechCustomConfiguration`; extend `ReaderPreferences` (`speechEngine`, `speechStyle`, `speechCustomConfiguration`) with `decodeIfPresent` backwards compatibility while keeping `hasCustomTypography` & `resetTypographyDefaults()` strictly isolated from all speech settings.
8. `Sources/NativeSpeakerCore/Models.swift` — Add `ExplanationFollowUp` and optional-decoded `followUps: [ExplanationFollowUp]` on `LookupHistoryItem` (zero changes to `ReadingDocument`).
9. `Sources/NativeSpeakerCore/ExplanationPromptTemplate.swift` — Add `FollowUpRequest` and `makeFollowUpPrompt(for:)`.
10. `Sources/NativeSpeakerCore/ExplanationResultParser.swift` — Add `parsePlainTextFromResponsesData(_:)` reusing `OpenAIResponsesResponseEnvelope`.
11. `Sources/NativeSpeakerCore/AIClient.swift` — Add `askFollowUp(_:apiKey:)` to `AIClient`, `OpenAIResponsesClient` (Responses + Chat Completions), and `PreviewAIClient`.
12. `Sources/NativeSpeakerCore/ReadingRepository.swift` — Add `appendFollowUp(_:toHistoryItemID:)` and `deleteFollowUp(id:fromHistoryItemID:)` to `ReadingRepository` & `LocalReadingRepository`.
13. `Sources/NativeSpeakerCore/HistoryQuery.swift` — Search `item.followUps` (`question` & `answer`) in `HistoryQuery.filter`; append `"追问笔记"` section in `HistoryClipboardFormatter.format(item:)` when non-empty.
14. `Sources/NativeSpeakerApp/SpeechService.swift` — Hybrid `@MainActor` engine managing `AVAudioPlayer` (cached/online WAV & MP3) + `AVSpeechSynthesizer` (offline + instant fallback), `loadingSpeechID`, generation/task cancellation race guard, Swift-6-safe `nonisolated` `AVAudioPlayerDelegate` & `AVSpeechSynthesizerDelegate`, and `installedOfflineVoiceQuality(for:)`.
15. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Wire `SpeechAPIKeyStore`, `SpeechAudioCache`, `OnlineSpeechSynthesisClient`, speech Keychain draft/status/save/remove, cache size & clear, hybrid `toggleSpeak` with fallback status toast, Follow-up Q&A (`askingFollowUpItemID`, `followUpErrorMessage`, `askFollowUp`, `deleteFollowUp`), and bump fallback version to `"0.44.0"` / `"44"`.
16. `Sources/NativeSpeakerApp/ReaderPane.swift` — Add fixed-size `isLoading` spinner state (`28×28` circle, zero layout shift) on `FloatingSelectionPill`'s Listen button.
17. `Sources/NativeSpeakerApp/ExplanationPanel.swift` — Add fixed-size speech `isLoading` state on Note header Listen button & `PhraseCapsuleChip`, and add whisper-quiet `FollowUpSectionView` (borderless annotations, hover-safe delete, single-line idle input, focus-revealed 3 quick-ask chips with `0.18s` macOS blur guard, calm loading pulse, `ScrollViewReader` auto-scroll).
18. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Upgrade `Section("Pronunciation")` (5-tier Voice Engine picker, offline voice quality tip, 3-tier Style picker for online engines, per-engine Speech API Key block with OpenAI shared-key reuse indicator & Gemini free-tier privacy note, Custom disclosure fields, expressive `Test Voice` sample `"Ohhhh, I didn't realize you meant that!"`, and Audio Cache size + Clear button) and update `Section("Privacy")`.
19. `Scripts/package-macos-app.sh` — Bump `VERSION="0.44.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-44}"`.
20. `Sources/NativeSpeakerCoreChecks/main.swift` — Add 7 deterministic TDD checks using temp dirs, `InMemoryKeychainStore`, isolated `UserDefaults`, and existing `StubURLProtocol`.

### Modified Documentation Files (Lightweight Cadence)
21. `STATE.md` — Update snapshot to R86 (`0.44.0` build `44`, tag `r86-expressive-speech-followup`).
22. `Docs/maintenance-log.md` — Prepend concise R86 log entry.
23. `Docs/manual-app-smoke-test.md` — Add R86 manual acceptance checklist.
24. `README.md` — Briefly document expressive neural speech (5 presets, cache, offline anti-spelling fallback) and Follow-up Q&A; update version to `0.44.0` build `44`.

---

## 2. Interface Contracts & Exact Behavior

### Component 1: Core Speech Preferences, Keychain, Normalizer, Cache & Synthesis (`NativeSpeakerCore`)

#### `Sources/NativeSpeakerCore/KeychainStore.swift`
Extend `NativeSpeakerKeychainAccount`:
```swift
public static func speechAPIKeyAccount(forEngineID engineID: String) -> String {
    let trimmed = engineID.trimmingCharacters(in: .whitespacesAndNewlines)
    let resolvedID = SpeechEngineKind(rawValue: trimmed)?.rawValue ?? SpeechEngineKind.custom.rawValue
    return "speech-api-key.\(resolvedID)"
}
```

#### `Sources/NativeSpeakerCore/FileStore.swift`
Add:
```swift
public func speechCacheDirectory() throws -> URL {
    let directory = rootDirectory.appending(path: "SpeechCache", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
}
```

#### `Sources/NativeSpeakerCore/ReaderPreferences.swift`
Add public types (all `Codable, Equatable, Sendable` + `CaseIterable, Identifiable` on enums):
```swift
public enum SpeechEngineKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case systemOffline = "system-offline"
    case gemini = "gemini"
    case xaiGrok = "xai-grok"
    case openAI = "openai"
    case custom = "custom"

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .systemOffline: "System Offline"
        case .gemini: "Gemini"
        case .xaiGrok: "xAI Grok"
        case .openAI: "OpenAI"
        case .custom: "Custom"
        }
    }
    public var isOnline: Bool {
        self != .systemOffline
    }
    public var subtitle: String {
        switch self {
        case .systemOffline: "Free offline macOS voices with interjection cleanup."
        case .gemini: "Expressive Gemini 2.5 Flash TTS (free tier available in Google AI Studio)."
        case .xaiGrok: "Natural conversational xAI Grok TTS."
        case .openAI: "Expressive OpenAI gpt-4o-mini-tts (reuses OpenAI key if saved)."
        case .custom: "OpenAI-compatible /audio/speech proxy or gateway."
        }
    }
}

public enum SpeechStylePreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case conversational
    case warmNarrative
    case crispCoach

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .conversational: "Natural"
        case .warmNarrative: "Storyteller"
        case .crispCoach: "Coach"
        }
    }
    public var promptGuidance: String {
        switch self {
        case .conversational: "natural, warm conversational"
        case .warmNarrative: "calm, expressive warm storyteller"
        case .crispCoach: "clear, articulate English reading coach"
        }
    }
}

public struct SpeechCustomConfiguration: Codable, Equatable, Sendable {
    public var baseURL: String
    public var model: String
    public var voice: String

    public init(baseURL: String = "", model: String = "gpt-4o-mini-tts", voice: String = "coral") {
        self.baseURL = baseURL
        self.model = model
        self.voice = voice
    }

    public static let `default` = SpeechCustomConfiguration()

    public var normalized: SpeechCustomConfiguration {
        SpeechCustomConfiguration(
            baseURL: baseURL.trimmingCharacters(in: .whitespacesAndNewlines),
            model: model.trimmingCharacters(in: .whitespacesAndNewlines),
            voice: voice.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}
```
Also add on `SpeechRatePreset`:
```swift
public var audioPlayerRate: Float {
    switch self {
    case .slow: 0.85
    case .normal: 1.0
    case .brisk: 1.15
    }
}
public var promptGuidance: String {
    switch self {
    case .slow: "slightly measured, relaxed"
    case .normal: "natural everyday"
    case .brisk: "slightly brisk, lively"
    }
}
```
Extend `ReaderPreferences`:
- Add stored properties with defaults:
  - `public var speechEngine: SpeechEngineKind = .systemOffline`
  - `public var speechStyle: SpeechStylePreset = .conversational`
  - `public var speechCustomConfiguration: SpeechCustomConfiguration = .default`
- Keep `init(...)` backwards-compatible with default arguments for all new properties.
- Decode all 3 new fields via `decodeIfPresent` inside `init(from decoder:)` defaulting to `Self.default` values.
- `normalized` also normalizes `speechCustomConfiguration`.
- **`hasCustomTypography` and `resetTypographyDefaults()` MUST remain untouched** (never check or reset `speechEngine`, `speechStyle`, `speechCustomConfiguration`, `speechAccent`, or `speechRate`).

#### `Sources/NativeSpeakerCore/SpeechAPIKeyStore.swift`
```swift
public struct SpeechAPIKeyStore: Sendable {
    private let secretStore: any KeychainStoring

    public init(secretStore: any KeychainStoring = KeychainStore()) {
        self.secretStore = secretStore
    }

    public func readDedicatedKey(for engine: SpeechEngineKind) throws -> String?
    public func hasDedicatedKey(for engine: SpeechEngineKind) throws -> Bool
    public func saveDedicatedKey(_ value: String, for engine: SpeechEngineKind) throws
    public func deleteDedicatedKey(for engine: SpeechEngineKind) throws

    public func effectiveKey(
        for engine: SpeechEngineKind,
        providerKeyStore: ProviderAPIKeyStore
    ) throws -> (key: String, usesSharedOpenAIKey: Bool)?
}
```
- Rules:
  - `saveDedicatedKey` trims whitespace and throws `SpeechSynthesisError.missingAPIKey` if empty or if `engine == .systemOffline`.
  - `effectiveKey(for:providerKeyStore:)`:
    - If `engine == .systemOffline`, return `nil`.
    - Check `readDedicatedKey(for: engine)` first → if present, return `(key, false)`.
    - If `engine == .openAI`, check `providerKeyStore.readKey(forPresetID: AIProviderPreset.openAI.id)` → if present, return `(key, true)`.
    - Otherwise return `nil`.
  - `deleteDedicatedKey(for:)` deletes ONLY `speech-api-key.<engine.rawValue>` and NEVER deletes `api-key.openai`.

#### `Sources/NativeSpeakerCore/OfflineSpeechTextNormalizer.swift`
```swift
public enum OfflineSpeechTextNormalizer {
    public static func normalize(_ text: String) -> String
}
```
- Pure, deterministic, conservative regex-based cleanup strictly for offline `AVSpeechSynthesizer`:
  1. Match word-bounded elongated interjections (case-insensitive) and replace while preserving natural casing (note: all-caps like `OHHHH` becomes `"Oh"` instead of `"OH"`, preventing macOS from spelling `"O-H"`!):
     - `\bo+h{2,}\b` or `\bo{3,}h+\b` → `oh` / `Oh`
     - `\ba+h{2,}\b` or `\ba{3,}h+\b` → `ah` / `Ah`
     - `\bu+h{2,}\b` or `\bu{3,}h+\b` → `uh` / `Uh`
     - `\bu+m{2,}\b` or `\bu{3,}m+\b` → `um` / `Um`
     - `\bh+m{3,}\b` → `hmm` / `Hmm`
     - `\bs+h{3,}\b` → `shh` / `Shh`
     - `\bn+o{3,}\b` → `no` / `No`
     - `\bs+o{3,}\b` → `so` / `So`
     - `\by+e{2,}s{2,}\b` or `\by+e+s{3,}\b` or `\by+e{3,}s+\b` → `yes` / `Yes`
     - `\bw+o{3,}w+\b` or `\bw+o+w{3,}\b` → `wow` / `Wow`
     - `\bw+h?o+a{2,}h*\b` or `\bw+h?o{3,}a+h*\b` → `whoa` / `Whoa`
  2. General fallback for any remaining alphabetic token containing a 3+ identical-letter run (`([A-Za-z])\1{2,}`): skip exact tokens `"www"` (case-insensitive) and `"III"` (Roman numeral), and collapse runs of 3+ identical letters down to 1 letter (or 2 if vowel/common? Actually collapsing 3+ identical letters to 1 letter fixes `"pleaaase"` → `"please"`, `"waitttt"` → `"wait"`, `"realllly"` → `"really"` — wait: `"realllly"` has 2 `l`s normally, `"soooo"` has 1 `o`, `"pleaaase"` has 1 `a`; collapsing `([A-Za-z])\1{2,}` to `$1` turns `"realllly"` → `"realy"` which still pronounces naturally as "really", and `"pleaaase"` → `"please"`, `"waitttt"` → `"wait"`, while NEVER touching 2-letter doubles like `"see"`, `"feel"`, `"book"`, `"really"`!).
  3. Collapse casing helper: if original matched word is ALL UPPERCASE (`word == word.uppercased() && word != word.lowercased()`), return capitalized (`"Oh"`, `"No"`), else if first character is uppercase return capitalized (`"Oh"`), else lowercase (`"oh"`).

#### `Sources/NativeSpeakerCore/SpeechAudioCache.swift`
```swift
public struct SpeechAudioCache: Sendable {
    public static let defaultMaxBytes: Int = 50 * 1024 * 1024 // 50 MB
    public static let defaultMaxFiles: Int = 200

    public init(
        fileStore: FileStore = .applicationSupportStore(),
        maxBytes: Int = defaultMaxBytes,
        maxFiles: Int = defaultMaxFiles
    )

    public static func cacheKey(
        engine: SpeechEngineKind,
        style: SpeechStylePreset,
        accent: SpeechAccent,
        rate: SpeechRatePreset,
        model: String,
        voice: String,
        text: String,
        emotionHint: String?
    ) -> String // lowercase hex SHA-256

    public func cachedClip(forKey key: String) -> SynthesizedAudioClip?
    public func store(_ clip: SynthesizedAudioClip, forKey key: String) throws -> URL
    public func totalByteSize() -> Int
    public func clearAll() throws
}
```
- `cachedClip(forKey:)`: checks `<SpeechCache>/<key>.wav` and `<SpeechCache>/<key>.mp3`; if found, updates file modification date (`[.modificationDate: Date()]`) for LRU freshness and returns `SynthesizedAudioClip(data: ..., fileExtension: ...)`.
- `store(_:forKey:)`: writes atomically, then prunes oldest files by `contentModificationDateKey` until `totalBytes <= maxBytes && count <= maxFiles`.

#### `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift`
```swift
public struct SpeechSynthesisRequest: Equatable, Sendable {
    public var text: String
    public var engine: SpeechEngineKind
    public var style: SpeechStylePreset
    public var accent: SpeechAccent
    public var rate: SpeechRatePreset
    public var customConfiguration: SpeechCustomConfiguration
    public var emotionHint: String?

    public init(
        text: String,
        engine: SpeechEngineKind,
        style: SpeechStylePreset = .conversational,
        accent: SpeechAccent = .us,
        rate: SpeechRatePreset = .normal,
        customConfiguration: SpeechCustomConfiguration = .default,
        emotionHint: String? = nil
    )
}

public struct SynthesizedAudioClip: Equatable, Sendable {
    public var data: Data
    public var fileExtension: String // "wav" or "mp3"
    public var appliesClientPlaybackRate: Bool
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
}

public enum WAVEncoder {
    public static func wrapPCM16Mono(_ pcmData: Data, sampleRate: Int = 24_000) -> Data
}

public protocol SpeechSynthesisClient: Sendable {
    func synthesize(_ request: SpeechSynthesisRequest, apiKey: String) async throws -> SynthesizedAudioClip
}
```
- **Pure-Swift `WAVEncoder.wrapPCM16Mono`**:
  - 44-byte little-endian header: `"RIFF"`, `UInt32(36 + pcmData.count)`, `"WAVE"`, `"fmt "`, `UInt32(16)`, `UInt16(1)` (PCM), `UInt16(1)` (mono), `UInt32(sampleRate)`, `UInt32(sampleRate * 2)` (byteRate), `UInt16(2)` (blockAlign), `UInt16(16)` (bitsPerSample), `"data"`, `UInt32(pcmData.count)`, followed by `pcmData`.
- **`OnlineSpeechSynthesisClient: SpeechSynthesisClient`** (injectable `session: URLSession = .shared`, `timeoutInterval = 20`):
  - **Gemini (`.gemini`)**:
    - URL: `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent`
    - Headers: `x-goog-api-key: <apiKey>`, `Content-Type: application/json` (NEVER put API key in URL query string!)
    - Voice: `.conversational → "Aoede"`, `.warmNarrative → "Kore"`, `.crispCoach → "Puck"`
    - Prompt text: builds delivery instruction (`accent.title`, `style.promptGuidance`, `rate.promptGuidance`, optional `emotionHint`, explicit instruction to pronounce conversational interjections like `'ohhhh'` / `'ummm'` naturally rather than spelling letters, and to speak ONLY the quoted text).
    - JSON payload: `contents: [{role: "user", parts: [{text: prompt}]}]`, `generationConfig: {responseModalities: ["AUDIO"], speechConfig: {voiceConfig: {prebuiltVoiceConfig: {voiceName: voice}}}}`.
    - Decodes `candidates[0].content.parts` (first part with `inlineData.data`), base64-decodes audio bytes:
      - If `mimeType` contains `"mpeg"` / `"mp3"` → `SynthesizedAudioClip(data: raw, fileExtension: "mp3", appliesClientPlaybackRate: true)`
      - If `mimeType` contains `"wav"` → `SynthesizedAudioClip(data: raw, fileExtension: "wav", appliesClientPlaybackRate: true)`
      - Otherwise (raw PCM like `audio/L16;codec=pcm;rate=24000`) → parse `rate=` integer if present (default `24_000`), wrap with `WAVEncoder.wrapPCM16Mono(raw, sampleRate: rate)` → `SynthesizedAudioClip(data: wav, fileExtension: "wav", appliesClientPlaybackRate: true)`.
  - **xAI Grok (`.xaiGrok`)**:
    - URL: `https://api.x.ai/v1/tts`
    - Headers: `Authorization: Bearer <apiKey>`, `Content-Type: application/json`
    - Voice: `.conversational → "ara"`, `.warmNarrative → "sal"`, `.crispCoach → "eve"`
    - JSON body: `{"text": trimmedText, "voice_id": voice, "language": request.accent.languageCode}`
    - Validates non-empty response bytes → `SynthesizedAudioClip(data: data, fileExtension: "mp3", appliesClientPlaybackRate: true)`.
  - **OpenAI (`.openAI`) & Custom (`.custom`)**:
    - OpenAI URL: `https://api.openai.com/v1/audio/speech`, model: `"gpt-4o-mini-tts"`, voice: `.conversational → "coral"`, `.warmNarrative → "sage"`, `.crispCoach → "alloy"`.
    - Custom URL: `normalizedBaseURL` (validate http/https + host, append `/audio/speech` unless already ending in `/audio/speech`), validate non-empty `model` and `voice`.
    - Headers: `Authorization: Bearer <apiKey>`, `Content-Type: application/json`
    - JSON body: `model`, `input: trimmedText`, `voice`, `response_format: "mp3"`, `speed: Double(request.rate.audioPlayerRate)`. Include `instructions` field ONLY when `engine == .openAI` OR `model.lowercased().contains("gpt-4o")` (so legacy `tts-1` / strict proxies never reject unknown fields).
    - Returns `SynthesizedAudioClip(data: data, fileExtension: "mp3", appliesClientPlaybackRate: false)` (speed already applied server-side!).
  - **Error classification & redaction**:
    - HTTP `401` / `403` → `.authenticationFailed(request.engine)`
    - HTTP `429` → `.rateLimited(request.engine)`
    - Other non-2xx → extract safe message, redact BOTH `sk-[A-Za-z0-9_\-\*]{4,}` AND `AIza[A-Za-z0-9_\-]{6,}` → `.requestFailed(statusCode, redactedMessage)`.
    - Network `URLError` (excluding `.cancelled`, which rethrows `CancellationError`) → `.networkFailure(shortDescription)`.
  - **Cache key helpers**: expose `static func resolvedModelAndVoice(for request: SpeechSynthesisRequest) -> (model: String, voice: String)` so `SpeechService` computes cache keys deterministically!

---

### Component 2: Follow-up Q&A Models, Prompt, AIClient, Repository & Query (`NativeSpeakerCore`)

#### `Sources/NativeSpeakerCore/Models.swift`
```swift
public struct ExplanationFollowUp: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var question: String
    public var answer: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        question: String,
        answer: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.question = question
        self.answer = answer
        self.createdAt = createdAt
    }
}
```
- On `LookupHistoryItem`:
  - Add `public var followUps: [ExplanationFollowUp]` (default `[]` in `init`).
  - Add `case followUps` to `CodingKeys`.
  - In `init(from decoder:)`: `self.followUps = try container.decodeIfPresent([ExplanationFollowUp].self, forKey: .followUps) ?? []`.
  - Keep `ReadingDocument` 100% unchanged!

#### `Sources/NativeSpeakerCore/ExplanationPromptTemplate.swift`
```swift
public struct FollowUpRequest: Equatable, Sendable {
    public var selectedText: String
    public var surroundingContext: String
    public var explanationSummary: String
    public var grammarNotes: String
    public var naturalExpressionNotes: String
    public var previousTurns: [ExplanationFollowUp]
    public var question: String
    public var documentKind: DocumentKind

    public init(...)
}
```
- `ExplanationPromptTemplate.makeFollowUpPrompt(for request: FollowUpRequest) -> String`:
  - Includes selected English, surrounding context, summary of prior explanation, up to **last 4 turns** (`request.previousTurns.suffix(4)`), and the new user question.
  - Instructs the coach to answer concisely in clear Chinese (2–5 sentences or short scannable lines; include natural English examples when asked), stay strictly grounded in the passage, and return plain readable text (no Markdown headings or JSON wrapper).

#### `Sources/NativeSpeakerCore/ExplanationResultParser.swift` & `AIClient.swift`
- `ExplanationResultParser.parsePlainTextFromResponsesData(_ data: Data) throws -> String`: decodes `OpenAIResponsesResponseEnvelope` and returns trimmed `outputText` (throws `AIClientError.invalidResponse` if empty).
- `AIClient`: add `func askFollowUp(_ request: FollowUpRequest, apiKey: String) async throws -> String`.
- `OpenAIResponsesClient.askFollowUp`: validates non-empty trimmed `question` & `apiKey`, sends `ExplanationPromptTemplate.makeFollowUpPrompt(for: request)` to `.responses` or `.chatCompletions`, parses plain text cleanly (redacting secrets in any HTTP error), and returns trimmed answer.
- `PreviewAIClient.askFollowUp`: returns a realistic deterministic Chinese preview coaching reply referencing `request.selectedText` and `request.question` (so Demo Mode & SmokeTests work offline with zero network calls!).

#### `Sources/NativeSpeakerCore/ReadingRepository.swift`
- Add to `ReadingRepository` protocol and `LocalReadingRepository`:
  - `func appendFollowUp(_ followUp: ExplanationFollowUp, toHistoryItemID itemID: UUID) throws`
  - `func deleteFollowUp(id followUpID: UUID, fromHistoryItemID itemID: UUID) throws`
- Both call `objectWillChange.send()`, mutate `history[index].followUps`, and call `try saveToDisk()`.

#### `Sources/NativeSpeakerCore/HistoryQuery.swift`
- `HistoryQuery.filter`: also returns `true` when any turn in `item.followUps` matches `trimmedQuery` in `question` or `answer`.
- `HistoryClipboardFormatter.format(item:)`: when `!item.followUps.isEmpty`, appends:
  ```text
  追问笔记
  Q: <question>
  A: <answer>
  ```
  (separating multiple turns cleanly with a blank line; omitting the section completely when empty!).

---

### Component 3: Hybrid Speech Service & ViewModel Wiring (`NativeSpeakerApp`)

#### `Sources/NativeSpeakerApp/SpeechService.swift`
- `@MainActor final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate`:
  - `@Published private(set) var activeSpeechID: String?`
  - `@Published private(set) var loadingSpeechID: String?`
  - `@Published private(set) var isSpeaking = false`
  - Owns `synthesizer: AVSpeechSynthesizer`, `audioPlayer: AVAudioPlayer?`, `activeUtteranceToken: ObjectIdentifier?`, `activePlayerToken: ObjectIdentifier?`, `playbackGeneration: UUID`, `activeFetchTask: Task<Void, Never>?`.
  - **`toggleSpeak(...)` API**:
    - Takes `text: String`, `id: String`, `preferences: ReaderPreferences`, `apiKey: String?`, `cache: SpeechAudioCache`, `client: any SpeechSynthesisClient`, `emotionHint: String? = nil`, `onCacheUpdated: (() -> Void)? = nil`, `onFallbackNotice: ((String) -> Void)? = nil`.
    - If `(isSpeaking && activeSpeechID == id) || loadingSpeechID == id` → call `stop()` and return!
    - If `preferences.speechEngine == .systemOffline` → call `speakOffline(text: trimmed, id: id, accent: preferences.speechAccent, rate: preferences.speechRate)` immediately.
    - If online engine:
      1. Compute `cacheKey` via `SpeechAudioCache.cacheKey(...)`.
      2. If `let cached = cache.cachedClip(forKey: cacheKey)` → play immediately via `playAudioClip(cached, id: id, rate: preferences.speechRate)` (zero loading spinner, 0ms latency!).
      3. Else if `apiKey == nil` → immediately `speakOffline(...)` + call `onFallbackNotice?("No \(preferences.speechEngine.title) speech key saved — played offline.")`.
      4. Else:
         - Call `stop()` first (cancels prior fetch + stops prior audio), allocate fresh `generation = UUID()`, set `playbackGeneration = generation`, `loadingSpeechID = id`.
         - Launch `activeFetchTask = Task { ... }`:
           - `let clip = try await client.synthesize(request, apiKey: key)`
           - `guard !Task.isCancelled, self.playbackGeneration == generation else { return }`
           - Store clip in `cache` (`_ = try? cache.store(clip, forKey: cacheKey)`), call `onCacheUpdated?()`.
           - Clear `loadingSpeechID = nil` and call `playAudioClip(clip, id: id, rate: preferences.speechRate)`.
         - In `catch`: if `error is CancellationError` or `self.playbackGeneration != generation`, return silently. Otherwise clear `loadingSpeechID = nil`, call `speakOffline(...)`, and call `onFallbackNotice?(fallbackReasonMessage(for: error, engine: preferences.speechEngine))`!
  - **`speakOffline`**: runs `OfflineSpeechTextNormalizer.normalize(text)` BEFORE constructing `AVSpeechUtterance`! Keeps the exact race-safe token ordering from R85.
  - **`playAudioClip`**: builds `AVAudioPlayer(data: clip.data)`. If `clip.appliesClientPlaybackRate && rate != .normal`, sets `player.enableRate = true; player.rate = rate.audioPlayerRate`. Assigns `player.delegate = self`, `activePlayerToken = ObjectIdentifier(player)`, `activeSpeechID = id`, `isSpeaking = true`, `audioPlayer = player`, calls `player.prepareToPlay(); player.play()`.
  - **Swift 6 strict-concurrency delegates**:
    - `nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool)` and `audioPlayerDecodeErrorDidOccur` extract `let token = ObjectIdentifier(player)` BEFORE hopping to `Task { @MainActor [weak self] in self?.handleAudioPlayerEnded(token: token) }`.
  - **Offline voice quality inspector**:
    ```swift
    struct OfflineVoiceQualityInfo: Equatable {
        let voiceName: String
        let qualityLabel: String // "Compact" / "Enhanced" / "Premium"
        let isCompactOnly: Bool
    }
    static func installedOfflineVoiceQuality(for accent: SpeechAccent) -> OfflineVoiceQualityInfo
    ```

#### `Sources/NativeSpeakerApp/ReaderViewModel.swift`
- Add `private let speechAPIKeyStore: SpeechAPIKeyStore`, `private let speechAudioCache: SpeechAudioCache`, `private let speechSynthesisClient: any SpeechSynthesisClient`.
- Published speech Settings state (isolated draft pattern):
  - `@Published var speechAPIKeyDraft = ""`
  - `@Published private(set) var hasSavedDedicatedSpeechAPIKey = false`
  - `@Published private(set) var isUsingSharedOpenAISpeechKey = false`
  - `@Published var speechKeyErrorMessage: String?`
  - `@Published private(set) var speechCacheByteCount: Int = 0`
  - Methods: `refreshSpeechKeyStatus()`, `saveSpeechAPIKeyDraft() -> Bool`, `removeDedicatedSpeechAPIKey()`, `clearSpeechCache()`, `refreshSpeechCacheSize()`.
  - Wire `beginSettingsSession()` to call `refreshSpeechKeyStatus()` + `refreshSpeechCacheSize()`, `saveAPIKey()` to also save non-empty `speechAPIKeyDraft` cleanly, and `cancelSettingsEdits()` to reset `speechAPIKeyDraft = ""` + `speechKeyErrorMessage = nil`.
- Published Follow-up Q&A state:
  - `@Published private(set) var askingFollowUpItemID: UUID?`
  - `@Published var followUpErrorMessage: String?`
  - `static let maxFollowUpsPerItem = 10`
  - `func askFollowUp(question: String, for item: LookupHistoryItem)` — trims question, guards non-empty, guards `askingFollowUpItemID == nil`, guards `item.followUps.count < Self.maxFollowUpsPerItem`, captures `targetItemID`, `activeProviderPresetID`, `activeProviderConfiguration`, and `usesPreview` (`isDemoMode` or item's document is Demo and no live key) before `await`, calls `client.askFollowUp(request, apiKey:)`, appends via `repository.appendFollowUp(turn, toHistoryItemID: targetItemID)` even if user navigated away during `await`!
  - `func deleteFollowUp(_ followUp: ExplanationFollowUp, from item: LookupHistoryItem)` — calls `repository.deleteFollowUp(id: followUp.id, fromHistoryItemID: item.id)` and shows subtle confirmation toast.
  - Clear `followUpErrorMessage = nil` when switching documents, opening another history item, or clearing selection.
- Bump fallback `currentAppVersion` / `currentAppBuildNumber` to `"0.44.0"` / `"44"`.

---

### Component 4: Frontend Craft UI Updates (`ReaderPane`, `ExplanationPanel`, `SettingsSheet`)

#### `Sources/NativeSpeakerApp/ReaderPane.swift`
- In `FloatingSelectionPill`:
  - Compute `isLoadingSelection = speechService.loadingSpeechID == "selection"` and `isSpeakingSelection = speechService.isSpeaking && speechService.activeSpeechID == "selection"`.
  - Keep the `28×28` circle hit area **strictly fixed size**: when `isLoadingSelection`, render `ProgressView().controlSize(.mini)` centered inside the `28×28` circle with `Color.teal.opacity(0.14)` fill (zero horizontal shift on the pill!); tooltip `"Generating speech… (click to cancel)"`.

#### `Sources/NativeSpeakerApp/ExplanationPanel.swift`
- **Fixed-size loading state on Listen buttons**:
  - In `ExplanationNoteView`'s top `28×28` Listen circle and in `PhraseCapsuleChip`'s leading `14×14` icon slot: show `ProgressView().controlSize(.mini)` when `speechService.loadingSpeechID == targetID` without shifting text or layout!
- **`FollowUpSectionView` inside `ExplanationNoteView` (wrapped in `ScrollViewReader` inside `explainTabContent`)**:
  - Shown at the bottom of `ExplanationNoteView` whenever `let historyItem` exists (both freshly saved notes and reopened History Details).
  - **Existing `historyItem.followUps`** (only rendered when `!historyItem.followUps.isEmpty`):
    - Subtle `Divider().opacity(0.55)` followed by quiet `.subheadline.weight(.semibold).foregroundStyle(.secondary)` header `"追问笔记"` + muted count (`monospacedDigit()`).
    - Each `FollowUpTurnRow`:
      - Top row: compact `"Q"` capsule (`font(.caption2.weight(.semibold))`, `.teal`, `Color.teal.opacity(0.10)` fill) + `Text(turn.question)` (`.callout.weight(.medium)`, `.secondary`, `.fixedSize(horizontal: false, vertical: true)`) + `Spacer` + permanently mounted hover-fading trash button (`opacity(isHovering ? 0.75 : 0.0)`, `allowsHitTesting(isHovering)`, `frame(width: 22, height: 22)`).
      - Body: `Text(turn.answer)` (`.body`, `lineSpacing(5)`, `.textSelection(.enabled)`, `.fixedSize(horizontal: false, vertical: true)`).
      - Subtle `Divider().opacity(0.35)` between turns.
  - **Thinking placeholder** (when `viewModel.askingFollowUpItemID == historyItem.id`):
    - Calm `HStack` (`ProgressView().controlSize(.small)` + `"Thinking..."` `.caption.foregroundStyle(.secondary)`) + 2 soft pulsing rounded bars (`0.45 ↔ 0.85` pulse, static `0.55` under Reduce Motion).
  - **Inline error banner** (when `viewModel.followUpErrorMessage != nil`):
    - Soft amber strip with message + dismiss button (and `Open Settings` if `.missingKey`).
  - **Whisper-quiet Footer Composer**:
    - Separated from `自然表达提示` (or last turn) by `Divider().opacity(0.55)`.
    - **Focus-revealed 3 Quick-Ask Chips** (`"给两个生活例句"`, `"换更口语的说法"`, `"讲讲语气和潜台词"`):
      - Driven by `@State private var showQuickChips = false` + `@State private var blurCollapseTask: Task<Void, Never>?`.
      - On `isInputFocused == true`: cancel `blurCollapseTask`, set `showQuickChips = true` with `.easeOut(duration: 0.18)` (or `.easeOut(duration: 0.12)` under Reduce Motion).
      - On `isInputFocused == false`: start a `0.18s` cancellable sleep before setting `showQuickChips = false` so clicking any quick chip ALWAYS triggers its action cleanly on macOS!
      - Shown when `showQuickChips && !isAsking && historyItem.followUps.count < ReaderViewModel.maxFollowUpsPerItem`.
      - Wrapped in existing `PhraseCapsuleFlowLayout(spacing: 6)` so they adapt seamlessly even in `260–270pt` narrow split-screen columns!
      - Each chip uses `TactileNoteButtonStyle()` (`scaleEffect(0.96)`), subtle `Color.primary.opacity(0.045)` fill + `0.5pt` stroke, `.caption` text.
    - **Single-line Soft Input Bar**:
      - `TextField("Ask a follow-up...", text: $followUpDraft)` (`.textFieldStyle(.plain)`, `.callout`, `.focused($isInputFocused)`, `.onSubmit { submit() }`) + trailing concentric `26×26` send circle button (`arrow.up`, `.teal` when non-empty, disabled when empty or `isAsking`, `TactileNoteButtonStyle()`).
      - If `historyItem.followUps.count >= ReaderViewModel.maxFollowUpsPerItem`, show quiet caption `"Follow-up limit reached for this note (10). Delete an earlier note to ask more."`.
    - Auto-scroll anchor `.id("follow-up-bottom")` scrolled via `ScrollViewReader` whenever `historyItem.followUps.count` increments or `isAsking` becomes `true`.

#### `Sources/NativeSpeakerApp/SettingsSheet.swift`
- Upgrade `Section("Pronunciation")`:
  - `Picker("Voice Engine", selection: $viewModel.readerPreferences.speechEngine)` (`.menu` style or clean picker with all 5 `SpeechEngineKind` cases) + 1-line `.caption` subtitle describing the selected engine.
  - **If `.systemOffline`**:
    - Quiet info row showing current offline voice (`SpeechService.installedOfflineVoiceQuality(for: accent)`), e.g. `"Current voice: Samantha (Compact)"`. If `isCompactOnly`, show a 1-line `.caption` tip: `"Tip: Download free Enhanced/Premium voices in System Settings → Accessibility → Spoken Content for warmer offline speech."`
  - **If online engine (`.gemini`, `.xaiGrok`, `.openAI`, `.custom`)**:
    - `Picker("Style", selection: $viewModel.readerPreferences.speechStyle)` (`.segmented` — `Natural` / `Storyteller` / `Coach`).
    - Compact `SpeechAPIKeyBlock`:
      - Status banner showing one of:
        - `"Dedicated key saved for \(engine.title)"` (with borderless destructive `Remove` button)
        - `"Using your saved OpenAI API key"` (when `.openAI` and `isUsingSharedOpenAISpeechKey`)
        - `"No speech key saved for \(engine.title)"`
      - `SecureField` bound to `$viewModel.speechAPIKeyDraft` + inline `Save Key` button (disabled when draft empty).
      - If `.gemini`: quiet 1-line privacy note `"Google AI Studio free tier includes free TTS quota; Google notes free-tier inputs may help improve their services."`
      - If `.custom`: `DisclosureGroup("Custom speech endpoint")` with `Base URL`, `Model`, and `Voice` fields bound to `$viewModel.readerPreferences.speechCustomConfiguration`.
      - Inline `speechKeyErrorMessage` banner if any save/validation error occurs.
  - Keep `Accent` (`US English` / `UK English`), `Speed` (`0.85×` / `1.0×` / `1.15×`), and **`Test Voice`** button:
    - Speaks `"Ohhhh, I didn't realize you meant that!"` (id: `"settings-sample"`).
    - If `speechAPIKeyDraft` is non-empty when clicking `Test Voice`, saves the draft first (just like `Check Connection`!) before speaking!
    - Shows loading state (`"Generating..."`), playing state (`"Stop Sample"`), or idle (`"Test Voice"`).
  - Compact `Audio Cache` row (`LabeledContent` showing formatted byte size with `monospacedDigit()` + borderless `"Clear"` button disabled when `speechCacheByteCount == 0`).
  - Stop `"settings-sample"` when `speechEngine`, `speechStyle`, `speechAccent`, or `speechRate` changes, or on `.onDisappear`.
- Update `Section("Privacy")`:
  - `"Speech"` row: `"Offline by default; online voices send target phrase only"`.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Write these 7 deterministic checks FIRST (100% isolated temporary directories, `InMemoryKeychainStore`, isolated `UserDefaults`, and existing `StubURLProtocol` — NEVER touch real Keychain, live Application Support, or live network):

1. `offlineSpeechTextNormalizerCollapsesElongatedInterjectionsSafely`:
   - Verifies `"Ohhhh, really?"` → `"Oh, really?"`, `"OHHHH noooo!"` → `"Oh no!"`, `"ummmm... hmmmm, yessss!"` → `"um... hmm, yes!"`, `"soooo good"` → `"so good"`.
   - Verifies normal words & valid acronyms are untouched: `"I see how you feel about Book III on www.example.com."` stays identical!
2. `wavEncoderBuildsValidRIFFHeaderForPCM24kHz`:
   - Encodes 480 bytes of sample PCM16 data at `24_000 Hz`, verifies output length == `44 + 480`, ASCII magic `"RIFF"` / `"WAVE"` / `"fmt "` / `"data"`, little-endian chunk size (`36 + 480`), sample rate (`24_000`), mono channel (`1`), 16 bits/sample.
3. `speechAudioCacheStoresHitsEvictsLRUAndClears`:
   - Uses temp `FileStore` with tiny `maxBytes: 1200, maxFiles: 3`: stores 4 clips, verifies cache hit on recent clip, verifies oldest clip evicted via LRU, verifies `totalByteSize() <= 1200`, and verifies `clearAll()` resets `totalByteSize() == 0`.
4. `speechAPIKeyStoreIsolatesEnginesAndReusesOpenAIKeySafely`:
   - Uses `InMemoryKeychainStore`: verifies saving Gemini key does not leak to Grok/OpenAI; verifies `.openAI` `effectiveKey` falls back to `ProviderAPIKeyStore` `api-key.openai` (`usesSharedOpenAIKey == true`); verifies saving a dedicated `.openAI` speech key overrides it (`usesSharedOpenAIKey == false`); verifies `deleteDedicatedKey(for: .openAI)` removes only the speech key while preserving `api-key.openai`!
5. `onlineSpeechSynthesisClientFormatsRequestsAndRedactsErrors`:
   - Uses `StubURLProtocol` (remember to read `request.httpBody` or drain `httpBodyStream` when asserting body JSON):
     - Gemini request: asserts `x-goog-api-key` header (and NO key in URL query), decodes base64 PCM response into a valid `"RIFF"` WAV clip (`fileExtension == "wav"`, `appliesClientPlaybackRate == true`).
     - xAI Grok request: asserts `https://api.x.ai/v1/tts` + `Authorization: Bearer ...`, returns MP3 clip (`appliesClientPlaybackRate == true`).
     - OpenAI request: asserts `https://api.openai.com/v1/audio/speech` + `gpt-4o-mini-tts` + `instructions`, returns MP3 clip (`appliesClientPlaybackRate == false`).
     - 401 & 429 error cases + secret redaction (`AIza...` and `sk-...` never leaked in error descriptions).
6. `followUpPersistsBackwardsCompatiblyAndIntegratesSearchAndClipboard`:
   - Decodes a legacy `Library.json` history entry JSON *without* a `"followUps"` key → confirms `followUps.isEmpty`.
   - Uses temp `LocalReadingRepository`: records a lookup, calls `appendFollowUp`, reloads repository from disk, confirms `followUps` persisted and `Library.json` `documents` still has the exact 8 keys.
   - Verifies `HistoryQuery.filter` finds the item when searching text that exists ONLY inside `followUps.question` or `followUps.answer`.
   - Verifies `HistoryClipboardFormatter.format(item:)` includes `"追问笔记"` with `Q:` / `A:` when present, and omits it cleanly after `deleteFollowUp`.
   - Verifies `PreviewAIClient().askFollowUp(...)` returns a non-empty Chinese preview response.
7. `readerPreferencesSpeechFieldsRoundTripWithoutBreakingTypographyReset`:
   - Isolated `UserDefaults`: decodes legacy R85 JSON missing `speechEngine`/`speechStyle`/`speechCustomConfiguration` → defaults cleanly to `.systemOffline`, `.conversational`, `.default`.
   - Round-trips `.gemini`, `.warmNarrative`, custom config, and verifies `hasCustomTypography == false` when only speech fields changed, and `resetTypographyDefaults()` preserves ALL speech fields (`speechEngine`, `speechStyle`, `speechAccent`, `speechRate`, `speechCustomConfiguration`)!

---

## 4. Two-Batch Execution Plan (Hydrogen High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately if the same compile/test failure repeats twice):

### Batch 1 — Core Speech Engine, Follow-up Core Layer & All 7 TDD Checks
1. Add all 7 TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` first.
2. Implement Core speech & follow-up files:
   - `KeychainStore.swift`, `FileStore.swift`, `ReaderPreferences.swift`, `SpeechAPIKeyStore.swift`, `OfflineSpeechTextNormalizer.swift`, `SpeechAudioCache.swift`, `SpeechSynthesisClient.swift`
   - `Models.swift`, `ExplanationPromptTemplate.swift`, `ExplanationResultParser.swift`, `AIClient.swift`, `ReadingRepository.swift`, `HistoryQuery.swift`
3. Run `swift build`, `swift run NativeSpeakerCoreChecks`, `swift run NativeSpeakerExplainQualityChecks`, `swift run NativeSpeakerSmokeTests` and confirm 100% green before moving to Batch 2.

### Batch 2 — Hybrid Speech Service, Follow-up Studio UI, Settings, Docs & Git Closure
1. Upgrade `SpeechService.swift` (hybrid `AVAudioPlayer` + `AVSpeechSynthesizer`, `loadingSpeechID`, generation/cancel race guard, Swift 6 `nonisolated` delegates, offline anti-spelling fallback, offline voice quality detector).
2. Wire `ReaderViewModel.swift` (speech Keychain draft/save/remove, cache size/clear, fallback status toast, Follow-up Q&A async guard & persistence, fallback version `0.44.0` / `44`).
3. Update `ReaderPane.swift` (fixed-size `28×28` Listen loading state), `ExplanationPanel.swift` (fixed-size Listen loading state + whisper-quiet `FollowUpSectionView` with focus-revealed 3 quick chips & `0.18s` macOS blur guard + `ScrollViewReader`), and `SettingsSheet.swift` (5-tier `Section("Pronunciation")` + cache clear + updated `Section("Privacy")`).
4. Bump `Scripts/package-macos-app.sh` to `0.44.0` build `44`, update `STATE.md`, `Docs/maintenance-log.md`, `Docs/manual-app-smoke-test.md`, `README.md` (ZERO `/Users/` paths in tracked docs!).
5. Run full verification, commit, tag `r86-expressive-speech-followup`, push, and rebuild desktop `.app`:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
git grep -n '/Users/' -- '*.md' 'Docs/*.html' ':!Docs/r82-trust-safety-blueprint.md' ':!Docs/r83-sidebar-pdf-updater-blueprint.md' ':!Docs/r84-dedicated-bookshelf-blueprint.md' || true
```

After committing & tagging `r86-expressive-speech-followup` and pushing with `GIT_TERMINAL_PROMPT=0 git push origin main --tags`, rebuild and verify the desktop bundle so its timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```
