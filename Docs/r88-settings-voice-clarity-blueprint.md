# R88 Settings & Voice Clarity Upgrade — Zero-Ambiguity Implementation Blueprint

- **Round**: R88 (`r88-settings-voice-clarity`)
- **App Version Target**: `0.46.0` build `46` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Visual Temperament**: Calm Native macOS Studio — English primary UI chrome aligned with the rest of MurMur Reader (`Models | Voice | General`, `Test & Activate`, `Done`), paired with concise plain-Chinese explanations at every user-facing decision point (sidebar group purpose, model sync/diagnostics, protocol usage, voice gender/style, and inline TTS fallback feedback). Concentric border radii (`12pt` outer / `8pt` inner), `Color.teal` unified selection tint, `tabular-nums` (`monospacedDigit()`) on latency/counts/cache sizes, fixed-size spinner slots with zero layout shift, and crisp Light & Dark contrast.
- **Locked Product Decisions (from `/grill-me` alignment)**:
  1. **2-Group Sidebar & Clear Explain/Voice Independence**:
     - Consolidate the 3 sidebar groups (`PROVIDERS` / `ROUTERS` / `CUSTOM`) into **2 intuitive groups**: `OFFICIAL`（官方直连，用官网 Key）and `PROXY & CUSTOM`（中转与自定义：含 `OpenRouter`、`SiliconFlow` 聚合一 Key 多家 + `Custom` 手动中转），preserving all 11 existing preset IDs and per-preset Keychain slots (`api-key.<presetID>`) with zero migration loss.
     - Clearly communicate that **`Models` = 阅读精讲 & 追问** and **`Voice` = 朗读发音**, and the two can be freely mixed and matched (e.g., Explain on `DeepSeek` + Voice on `Gemini` reusing `api-key.gemini`).
  2. **Up-to-Date Late-2026 Models + Combo Model Picker + Persistent `/models` Auto-Sync**:
     - Upgrade all preset default & recommended models to late-2026 verified API IDs (e.g. OpenAI `gpt-6-luna`, Gemini `gemini-3.8-flash` + Gemini 4 `gemini-4-hydrogen` / `gemini-4-neon` / `gemini-4-carbon`, DeepSeek `deepseek-flash` / `deepseek-v4-pro` removing retired `deepseek-chat`, Anthropic `claude-haiku-5-5` / `claude-sonnet-5-5` / `claude-opus-5-5`, Qwen `qwen3.6-flash` / `qwen3.6-plus` / `qwen4-max`, Kimi `kimi-k3.1-pro-highspeed` / `kimi-k3.1-pro` / `kimi-k3`, GLM `glm-5.3-flash` / `glm-5.3` / `glm-5.4`, MiniMax `MiniMax-M4-Highspeed` / `MiniMax-M4` / `MiniMax-M3.1-Flash`, OpenRouter `google/gemini-3.8-flash`, SiliconFlow `deepseek-ai/DeepSeek-V4.1-Flash`), and conservatively auto-heal untouched deprecated defaults (`deepseek-v4-flash` / `deepseek-chat` → `deepseek-flash`, `gemini-2.5-flash` → `gemini-3.8-flash`, `gpt-4.1-mini` → `gpt-6-luna`).
     - Upgrade the `Model` card to a **Combo Selector** (editable input + always-clickable dropdown picker combining `Recommended` + `Account Models`) AND add persistent disk caching (`AIModelCatalogCache`) + silent 24h background `/models` auto-sync inside Settings for presets with saved keys + auto-open picker on manual `Sync` click.
     - Fix 400 unsupported-model diagnostics (`"supported API model names"`) to classify accurately as model-not-supported and offer a **1-click `"改用 <defaultModel> 并重测"`** recovery action in `SettingsSheet`.
  3. **Locked Protocol on Official/Router Presets + Plain-Chinese Protocol Guide on `Custom`**:
     - Official & Router presets lock `Protocol` as read-only in `Advanced` (with a 1-line plain-Chinese explanation) so ordinary users cannot accidentally switch Gemini/DeepSeek to an incompatible protocol.
     - Only `Custom` exposes the 3-option `Protocol` menu, paired with a plain-Chinese description of the selected protocol right beneath it.
  4. **Low-Latency Stable Voice (`gemini-3.8-flash-lite-tts`), Explicit Gendered Voices & Inline Feedback**:
     - Upgrade Gemini TTS default from retiring `gemini-2.5-flash-preview-tts` to **`gemini-3.8-flash-lite-tts`** (with dropdown selector for `gemini-3.8-flash-tts` and `gemini-2.5-flash-preview-tts` fallback).
     - Decouple **Voice** (explicitly labeled with gender & tone, e.g., `Kore · 女声（沉稳清晰）`, `Charon · 男声（沉稳播音）`) from **Style** (`Natural` / `Storyteller` / `Coach`), so changing style NEVER silently switches voice gender.
     - Shorten the Gemini TTS director prompt to prevent preview-style voice drift and lower latency, tighten request timeout to `15s`, and render an **inline playback status banner inside `Settings > Voice`** showing real latency ms, actual engine/model/voice used, cache hit, or exact plain-Chinese fallback reason whenever offline fallback occurs.
- **Out of Scope (Do NOT implement in R88)**:
  - Full-app Chinese/English localization toggle (`Localizable.xcstrings`) — deferred to a dedicated i18n round.
  - Streaming SSE text/audio playback or `gemini-4-live` WebSocket bidirectional voice.
  - Modifying `ReadingDocument`'s 8-field `Library.json` schema, `KeychainStore` service (`"NativeSpeakerReader"`), `BUNDLE_ID`, or `Application Support` directory name.
  - Adding third-party SwiftPM dependencies or unrequested telemetry/external catalog servers.

---

## 1. Exact File Change List

### New Files (`NativeSpeakerCore`)
1. `Sources/NativeSpeakerCore/AIModelCatalogCache.swift` — Disk-persisted `/models` catalog cache (`CachedModelCatalogEntry`, `AIModelCatalogCache`) stored at `<FileStore.rootDirectory>/DiscoveredModelsCache.json`, keyed by `presetID` + normalized `baseURL`, with 24h freshness TTL and zero secret storage.

### Modified Code Files
2. `Sources/NativeSpeakerCore/AIClient.swift` — Update `AIProviderConfiguration.defaultOpenAI.model` (and `OpenAIResponsesClient.init` default) to `"gpt-6-luna"`, and add `public var plainChineseDescription: String` to `AIEndpointKind`.
3. `Sources/NativeSpeakerCore/AIProviderPreset.swift` — Simplify `AIProviderCategory` to 2 groups (`.official`, `.proxyAndCustom`) with clear titles & Chinese helper descriptions; update all preset default/recommended models to late-2026 IDs; add plain-Chinese subtitles & `allowsProtocolSelection` (`requiresManualConnectionDetails`); expand `healLegacyConfiguration(_:)` for untouched deprecated defaults (`deepseek-v4-flash`, `deepseek-chat`, `gemini-2.5-flash`, `gpt-4.1-mini`).
4. `Sources/NativeSpeakerCore/AIModelDiscoveryClient.swift` — Expand `excludedSubstrings` to filter out image/video/rerank/audio/live non-chat models (`imagen`, `veo`, `aqa`, `rerank`, `bge-`, `flux`, `stable-diffusion`, `sora`, `transcribe`, `speech`, `live-`).
5. `Sources/NativeSpeakerCore/AIProviderDiagnostic.swift` — Add optional `public var suggestedModel: String? = nil` on `AIProviderDiagnostic`; expand Case C model-not-found detection to match `"supported api model"`, `"supported model"`, `"unsupported model"`, `"model is not supported"`, `"unknown_model"` with title `"模型名称不受支持或不存在 (\(statusCode))"`; populate `suggestedModel` when a non-custom preset's default model differs from the failing model.
6. `Sources/NativeSpeakerCore/ReaderPreferences.swift` — Add `GeminiSpeechModel` (`.flashLite` default `"gemini-3.8-flash-lite-tts"`, `.flash` `"gemini-3.8-flash-tts"`, `.legacy25FlashPreview` `"gemini-2.5-flash-preview-tts"`), `SpeechVoiceOption` (`id`, `name`, `genderLabel`, `toneDescription`, `displayTitle`), curated voice catalogs for `.gemini`, `.openAI`, and `.xaiGrok`, plus backwards-compatible `geminiSpeechModel`, `geminiVoiceID`, `openAIVoiceID`, `xaiVoiceID` fields on `ReaderPreferences` (strictly isolated from `hasCustomTypography` and `resetTypographyDefaults()`).
7. `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift` — Extend `SpeechSynthesisRequest` with `geminiModel: GeminiSpeechModel = .flashLite` and `voiceID: String? = nil`; update `resolvedModelAndVoice(for:)` so voice selection is strictly deterministic from `voiceID` (falling back to fixed default per engine: Gemini `"Kore"`, OpenAI `"coral"`, xAI `"ara"`) and NEVER flips gender on `style` change; update `synthesizeGemini` to call `models/\(request.geminiModel.rawValue):generateContent` with concise anti-drift prompt and `15s` default timeout.
8. `Sources/NativeSpeakerApp/SpeechService.swift` — Add `SpeechPlaybackResult` enum (`.online`, `.offlineFallback`, `.offline`), `@Published private(set) var lastPlaybackResult: SpeechPlaybackResult?`, `clearLastPlaybackResult()`, wall-clock latency measurement around `client.synthesize(...)`, and plain-Chinese `fallbackReasonMessage(for:engine:offlineVoiceName:)` including specific 401/404/429/timeout guidance with redacted details.
9. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Inject `AIModelCatalogCache(fileStore: fileStore)`; load cached discovered models into `discoveredModelsByPresetID` + `discoveredModelsFetchedAtByPresetID`; add silent 24h `autoSyncModelsIfNeeded(for:)` (only inside Settings when preset has a saved key and cache is missing/stale); update `fetchAvailableModels(autoOpenPicker: Bool = true)` to persist results to `AIModelCatalogCache` and emit `modelPickerOpenToken = UUID()` on manual sync; add `applySuggestedModelAndRetest(_ model: String)`; update `toggleSpeak` to pass `geminiModel` & `selectedVoiceID` and clear stale voice test feedback when speech preferences change; bump fallback version to `"0.46.0"` / `"46"`.
10. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Implement 2-group sidebar with subtle Chinese section subtitles, `Explain:` sticky footer labeling, Combo Model Selector (editable field + always-clickable `Models ▾` unified `ModelPickerPopover` with `Recommended` & `Account Models` + sync timestamp + auto-open on manual `Sync`), 1-click `"改用 <model> 并重测"` button in diagnostic card, read-only locked `Protocol` for non-custom presets + interactive `Protocol` with plain-Chinese description for `Custom`, and redesigned `Voice` tab with Explain/Voice mix-and-match notice, Gemini TTS `Model` selector, explicit gendered `Voice` selector decoupled from `Style`, and inline `lastPlaybackResult` status card beneath `Test Voice`.
11. `Scripts/package-macos-app.sh` — Bump `VERSION="0.46.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-46}"`.
12. `Sources/NativeSpeakerCoreChecks/main.swift` — Update assertions impacted by R88 defaults/categories and add **6 new deterministic TDD checks** covering all R88 contracts.

### Modified Documentation Files (Lightweight Cadence)
13. `STATE.md` — Update snapshot to R88 (`0.46.0` build `46`, tag `r88-settings-voice-clarity`).
14. `Docs/maintenance-log.md` — Prepend concise R88 log entry.
15. `Docs/manual-app-smoke-test.md` — Update Settings & Voice verification steps for R88.
16. `README.md` — Update version (`0.46.0` build `46`), AI Provider Settings, and Voice TTS model/voice notes.

---

## 2. Interface Contracts & Exact Behavior

### Component 1: Persistent `/models` Catalog Cache (`Sources/NativeSpeakerCore/AIModelCatalogCache.swift`)

```swift
public struct CachedModelCatalogEntry: Codable, Equatable, Sendable {
    public var baseURL: String
    public var models: [String]
    public var fetchedAt: Date

    public init(baseURL: String, models: [String], fetchedAt: Date = Date()) {
        self.baseURL = baseURL
        self.models = models
        self.fetchedAt = fetchedAt
    }
}

public struct AIModelCatalogCache: Sendable {
    public static let defaultTTL: TimeInterval = 24 * 60 * 60
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public init(fileStore: FileStore = .applicationSupportStore()) {
        self.fileURL = fileStore.rootDirectory.appending(path: "DiscoveredModelsCache.json")
    }

    public func loadAll() -> [String: CachedModelCatalogEntry]
    public func entry(forPresetID presetID: String, baseURL: String) -> CachedModelCatalogEntry?
    public func isFresh(entry: CachedModelCatalogEntry, ttl: TimeInterval = defaultTTL, now: Date = Date()) -> Bool
    public func save(models: [String], forPresetID presetID: String, baseURL: String, fetchedAt: Date = Date())
    public func clear(forPresetID presetID: String)
}
```

- **Base URL matching rule**: normalize `baseURL` via `trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()`. `entry(forPresetID:baseURL:)` returns `nil` if the stored `entry.baseURL` does not match the normalized target `baseURL` (prevents China/Global region switches from showing models cached from the other endpoint).
- **Atomic writes**: write JSON via `.atomic`, creating parent directories automatically; fail silently on corrupt files by returning `[:]`.
- **Zero secrets**: NEVER store API keys, auth headers, or raw HTTP error strings in `DiscoveredModelsCache.json`.

---

### Component 2: 2-Group Registry, Late-2026 Models & Protocol Lock (`AIProviderPreset.swift`, `AIClient.swift`)

#### `AIEndpointKind.plainChineseDescription` (`AIClient.swift`)
```swift
public var plainChineseDescription: String {
    switch self {
    case .chatCompletions:
        "通用标准协议（DeepSeek / Gemini / 国产模型 / 绝大多数中转站均用此项）"
    case .responses:
        "OpenAI 官方新一代协议（仅 OpenAI 官方及明确支持的代理使用）"
    case .anthropicMessages:
        "Anthropic Claude 原生协议（仅 Claude 官方或兼容 /v1/messages 的中转使用）"
    }
}
```
- Update `AIProviderConfiguration.defaultOpenAI.model` to `"gpt-6-luna"` and `OpenAIResponsesClient.init(model: ...)` default parameter to `"gpt-6-luna"`.

#### `AIProviderCategory` (`AIProviderPreset.swift`)
```swift
public enum AIProviderCategory: String, CaseIterable, Sendable {
    case official = "Official"
    case proxyAndCustom = "Proxy & Custom"

    public var chineseHint: String {
        switch self {
        case .official:
            "官方直连 · 用各平台官网 Key"
        case .proxyAndCustom:
            "一 Key 聚合平台或自定义中转"
        }
    }
}
```

#### Updated Preset Registry (Preserving All 11 Preset IDs & Order)
| ID | Category | Default Model | Recommended Models (`id`, `label`) | Plain-Chinese Subtitle |
|---|---|---|---|---|
| `openai` | `.official` | `gpt-6-luna` | `gpt-6-luna` (`Fast`), `gpt-6.2-sol` (`Balanced`), `gpt-6.3-astra` (`Flagship`) | `OpenAI 官方直连 · Key 可与 Voice 朗读共用` |
| `deepseek` | `.official` | `deepseek-flash` | `deepseek-flash` (`Fast · V4.1`), `deepseek-v4-pro` (`Pro`) | `DeepSeek 官方直连 · 性价比极高的阅读精讲主力` |
| `gemini` | `.official` | `gemini-3.8-flash` | `gemini-3.8-flash` (`Fast`), `gemini-4-hydrogen` (`G4 Fast`), `gemini-4-neon` (`G4 Balanced`), `gemini-4-carbon` (`G4 Pro`) | `Google AI Studio 官方直连 · Key 可与 Voice 朗读共用` |
| `anthropic` | `.official` | `claude-haiku-5-5` | `claude-haiku-5-5` (`Fast`), `claude-sonnet-5-5` (`Balanced`), `claude-opus-5-5` (`Flagship`) | `Anthropic 官方原生接口 · Claude 系列模型` |
| `kimi-moonshot` | `.official` | `kimi-k3.1-pro-highspeed` | `kimi-k3.1-pro-highspeed` (`Fast`), `kimi-k3.1-pro` (`Pro`), `kimi-k3` (`Standard`) | `月之暗面 Kimi 官方直连 · 支持国内/海外节点切换` |
| `qwen-dashscope` | `.official` | `qwen3.6-flash` | `qwen3.6-flash` (`Fast`), `qwen3.6-plus` (`Balanced`), `qwen4-max` (`Flagship`) | `阿里云百炼 / Model Studio 官方直连 · 支持国内/海外节点` |
| `glm-zhipu` | `.official` | `glm-5.3-flash` | `glm-5.3-flash` (`Fast`), `glm-5.3` (`Pro`), `glm-5.4` (`New`) | `智谱 GLM / Z.ai 官方直连 · 支持国内/海外节点` |
| `minimax` | `.official` | `MiniMax-M4-Highspeed` | `MiniMax-M4-Highspeed` (`Fast`), `MiniMax-M4` (`Pro`), `MiniMax-M3.1-Flash` (`Lite`) | `MiniMax 官方直连 · 支持国内/海外节点` |
| `openrouter` | `.proxyAndCustom` | `google/gemini-3.8-flash` | `google/gemini-3.8-flash` (`Fast`), `anthropic/claude-sonnet-5.5` (`Quality`), `deepseek/deepseek-v4-pro-0813` (`DeepSeek`) | `多模型聚合超市 · 一张 Key 调用各家模型` |
| `siliconflow` | `.proxyAndCustom` | `deepseek-ai/DeepSeek-V4.1-Flash` | `deepseek-ai/DeepSeek-V4.1-Flash` (`Fast`), `deepseek-ai/DeepSeek-V4-Pro` (`Pro`), `Qwen/Qwen3-32B` (`Qwen`) | `硅基流动聚合平台 · 支持国内/海外节点，一 Key 多模型` |
| `openai-compatible-custom` | `.proxyAndCustom` | `""` | `[]` | `手动接入第三方中转站、公司网关或本地 Ollama` |

- Add `public var allowsProtocolSelection: Bool { requiresManualConnectionDetails }` on `AIProviderPreset`.
- Expand `AIProviderPreset.healLegacyConfiguration(_:)`:
  - Matched preset `deepseek`: if trimmed model is `"deepseek-v4-flash"` or `"deepseek-chat"` → `"deepseek-flash"`.
  - Matched preset `gemini`: if trimmed model is `"gemini-2.5-flash"` → `"gemini-3.8-flash"`.
  - Matched preset `openai`: if trimmed model is `"gpt-4.1-mini"` → `"gpt-6-luna"`.
  - All other user-chosen models (e.g. `"deepseek-v4-pro"`, `"gemini-4-neon"`, `"kimi-k2.6"`, `"gpt-6.2-sol"`, custom models) MUST remain completely untouched!

---

### Component 3: Better `/models` Filtering & Unsupported-Model Diagnostics (`AIModelDiscoveryClient.swift`, `AIProviderDiagnostic.swift`)

- **`AIModelDiscoveryClient.excludedSubstrings`**:
  Add `"imagen"`, `"veo"`, `"aqa"`, `"rerank"`, `"bge-"`, `"flux"`, `"stable-diffusion"`, `"sora"`, `"transcribe"`, `"speech"`, `"live-"` alongside existing exclusions (`embedding`, `whisper`, `tts`, `dall-e`, `moderation`, `babbage-002`, `davinci-002`, `audio-preview`, `realtime`).
- **`AIProviderDiagnostic`**:
  - Add `public var suggestedModel: String?` (default `nil`).
  - In `requestFailedDiagnostic`, Case C triggers when `statusCode == 404` OR `normalizedMessage` contains any of:
    `"model not exist"`, `"does not exist"`, `"unknown model"`, `"unknown_model"`, `"model_not_found"`, `"not found"`, `"invalid model"`, `"supported api model"`, `"supported model"`, `"unsupported model"`, `"model is not supported"`.
  - Title: `"模型名称不受支持或不存在 (\(statusCode))"`.
  - Summary: `"\(providerName) 不支持模型「\(configuration.model)」，或接口路径有误。"`.
  - When `!preset.requiresManualConnectionDetails && !preset.configuration.model.isEmpty && configuration.model != preset.configuration.model`:
    - Set `suggestedModel = preset.configuration.model`.
    - Put `"当前官方可用默认模型为「\(preset.configuration.model)」，可直接点击上方一键切换并重测。"` as the first suggestion!

---

### Component 4: Stable Low-Latency Voice & Explicit Gendered Voices (`ReaderPreferences.swift`, `SpeechSynthesisClient.swift`, `SpeechService.swift`)

#### `GeminiSpeechModel` & `SpeechVoiceOption` (`ReaderPreferences.swift`)
```swift
public enum GeminiSpeechModel: String, CaseIterable, Identifiable, Codable, Sendable {
    case flashLite = "gemini-3.8-flash-lite-tts"
    case flash = "gemini-3.8-flash-tts"
    case legacy25FlashPreview = "gemini-2.5-flash-preview-tts"

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .flashLite: "3.8 Flash Lite · 极速推荐"
        case .flash: "3.8 Flash · 高质感"
        case .legacy25FlashPreview: "2.5 Preview · 旧版兼容"
        }
    }
}

public struct SpeechVoiceOption: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let genderLabel: String
    public let toneDescription: String

    public var displayTitle: String {
        "\(name) · \(genderLabel)（\(toneDescription)）"
    }
}
```
- **Curated Voice Catalogs (`SpeechVoiceOption.catalog(for engine: SpeechEngineKind)`)**:
  - `.gemini`:
    1. `Kore` — 女声（沉稳清晰） *(default)*
    2. `Aoede` — 女声（自然松弛）
    3. `Zephyr` — 女声（明快清亮）
    4. `Charon` — 男声（沉稳播音）
    5. `Puck` — 男声（轻快活力）
    6. `Fenrir` — 男声（富有张力）
  - `.openAI`:
    1. `coral` — 女声（自然温暖） *(default)*
    2. `sage` — 女声（知性平静）
    3. `shimmer` — 女声（柔和清脆）
    4. `alloy` — 中性（清晰标准）
    5. `ash` — 男声（沉稳自然）
    6. `onyx` — 男声（低沉醇厚）
  - `.xaiGrok`:
    1. `ara` — 女声（温暖自然） *(default)*
    2. `eve` — 女声（清晰活力）
    3. `sal` — 中性（沉稳叙述）
    4. `rex` — 男声（专业明朗）
  - `.systemOffline`, `.custom`: `[]`

- **`ReaderPreferences` additions (100% backwards-compatible `Codable`)**:
  - `public var geminiSpeechModel: GeminiSpeechModel = .flashLite`
  - `public var geminiVoiceID: String = "Kore"`
  - `public var openAIVoiceID: String = "coral"`
  - `public var xaiVoiceID: String = "ara"`
  - Helper `public func selectedVoiceID(for engine: SpeechEngineKind) -> String?` (returns normalized voice ID for `.gemini`/`.openAI`/`.xaiGrok`, falling back to engine default if empty or invalid; `nil` for `.systemOffline`/`.custom`).
  - Update `SpeechEngineKind.gemini.subtitle` to `"Google Gemini 3.8 Flash TTS（支持极速模式，可复用 Models 中的 Gemini Key）"`.
  - Keep `hasCustomTypography` and `resetTypographyDefaults()` strictly untouched (typography-only).

#### `OnlineSpeechSynthesisClient` (`SpeechSynthesisClient.swift`)
- Extend `SpeechSynthesisRequest`:
  - `public var geminiModel: GeminiSpeechModel = .flashLite`
  - `public var voiceID: String? = nil`
- Update `defaultTimeoutInterval` from `20` to `15` seconds so stuck requests fail fast instead of hanging.
- `resolvedModelAndVoice(for request: SpeechSynthesisRequest)`:
  - `.gemini`: `(request.geminiModel.rawValue, nonEmpty(request.voiceID) ?? "Kore")`
  - `.openAI`: `("gpt-4o-mini-tts", nonEmpty(request.voiceID) ?? "coral")`
  - `.xaiGrok`: `("xai-tts", nonEmpty(request.voiceID) ?? "ara")`
  - `.custom`: `(custom.model, custom.voice)`
  - `.systemOffline`: `("system-offline", request.accent.languageCode)`
  - **CRITICAL INVARIANT**: changing `request.style` (`Natural` / `Storyteller` / `Coach`) MUST NEVER change the resolved `voice`!
- **Concise Anti-Drift Gemini Prompt (`synthesizeGemini`)**:
  - Endpoint: `URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(request.geminiModel.rawValue):generateContent")!`
  - Prompt format (no wrapping quotes around `text`, no multi-sentence meta-instructions that trigger speaker role-play/drift):
    ```swift
    var directives = [
        "\(request.accent.title) accent",
        "\(request.style.promptGuidance) tone"
    ]
    if let hint = request.emotionHint?.trimmingCharacters(in: .whitespacesAndNewlines), !hint.isEmpty {
        directives.append(hint)
    }
    let prompt = "Read aloud (\(directives.joined(separator: ", "))):\n\n\(text)"
    ```

#### `SpeechService` Telemetry & Plain-Chinese Fallback (`SpeechService.swift`)
```swift
enum SpeechPlaybackResult: Equatable {
    case online(engine: SpeechEngineKind, model: String, voice: String, latencyMilliseconds: Int?, fromCache: Bool)
    case offlineFallback(engine: SpeechEngineKind, offlineVoiceName: String, reason: String)
    case offline(voiceName: String)
}
```
- Add `@Published private(set) var lastPlaybackResult: SpeechPlaybackResult?` and `func clearLastPlaybackResult()`.
- In `toggleSpeak`:
  - Pure offline engine → set `lastPlaybackResult = .offline(voiceName: offlineName)`.
  - Cache hit → set `lastPlaybackResult = .online(engine: request.engine, model: resolved.model, voice: resolved.voice, latencyMilliseconds: nil, fromCache: true)`.
  - Online fetch → measure wall-clock elapsed time (`max(1, Int(Date().timeIntervalSince(startedAt) * 1000))`), and on success set `lastPlaybackResult = .online(engine: request.engine, model: resolved.model, voice: resolved.voice, latencyMilliseconds: latencyMs, fromCache: false)`.
  - Any online error or missing key → play offline AND set `lastPlaybackResult = .offlineFallback(engine: preferences.speechEngine, offlineVoiceName: offlineName, reason: chineseReason)` AND invoke `onFallbackNotice?(chineseReason)`.
- `fallbackReasonMessage(for:engine:offlineVoiceName:)` outputs clear plain Chinese:
  - `.missingAPIKey`: `"尚未保存 \(engine.title) 语音 Key，已使用系统离线音（\(offlineVoiceName)）朗读。"`
  - `.authenticationFailed`: `"\(engine.title) 拒绝了当前 API Key（401/403），已回退到系统离线音（\(offlineVoiceName)）。"`
  - `.rateLimited`: `"\(engine.title) 语音请求触发限流（429），已回退到系统离线音（\(offlineVoiceName)）。"`
  - `.requestFailed(404, _)`: `"\(engine.title) 找不到该语音模型（404，可尝试切换其他模型），已回退到系统离线音（\(offlineVoiceName)）。"`
  - `.requestFailed(let code, let msg)`: `"\(engine.title) 语音接口返回 \(code)（\(msg.prefix(80))），已回退到系统离线音（\(offlineVoiceName)）。"`
  - `.networkFailure`: `"\(engine.title) 语音网络超时或不可达，已回退到系统离线音（\(offlineVoiceName)）。"`
  - default: `"\(engine.title) 在线语音暂不可用，已回退到系统离线音（\(offlineVoiceName)）。"`

---

### Component 5: `ReaderViewModel` & `SettingsSheet` Studio Refinements

#### `ReaderViewModel.swift`
- Properties:
  - `private let modelCatalogCache: AIModelCatalogCache` (initialized from `fileStore` or optional init parameter `modelCatalogCache: AIModelCatalogCache? = nil` defaulting to `AIModelCatalogCache(fileStore: fileStore)`).
  - `@Published private(set) var discoveredModelsFetchedAtByPresetID: [String: Date] = [:]`
  - `@Published private(set) var modelPickerOpenToken = UUID()`
- On `beginSettingsSession()` and `selectSettingsProviderPreset(_:)`:
  - Load cached entry from `modelCatalogCache.entry(forPresetID: preset.id, baseURL: draftConfig.baseURL)`:
    - If found: populate `discoveredModelsByPresetID[preset.id]` and `discoveredModelsFetchedAtByPresetID[preset.id]`.
    - If missing or `!modelCatalogCache.isFresh(entry:)`: if preset has a saved key in Keychain (after async check or `savedPresetIDsWithKeys.contains(preset.id)`), call `autoSyncModelsIfNeeded(for: preset.id)` silently (`autoOpenPicker: false`, `silentOnError: true`).
- Update `fetchAvailableModels(autoOpenPicker: Bool = true, silentOnError: Bool = false)`:
  - On success: persist via `modelCatalogCache.save(models: models, forPresetID: targetPresetID, baseURL: draftConfig.baseURL)`, update `discoveredModelsByPresetID[targetPresetID]` and `discoveredModelsFetchedAtByPresetID[targetPresetID]`, set `modelDiscoveryMessage = "已同步 \(models.count) 个可用模型"`, and if `autoOpenPicker && !models.isEmpty`, set `modelPickerOpenToken = UUID()`.
  - On failure when `silentOnError == true`: do NOT overwrite `modelDiscoveryMessage` or flash errors.
- Add `func applySuggestedModelAndRetest(_ model: String)`:
  - Sets `providerConfigurationDraft.model = model`, clears `settingsErrorMessage`, calls `testAndActivateSelectedProvider()`.
- In `readerPreferences` `didSet`:
  - If `speechEngine`, `geminiSpeechModel`, `geminiVoiceID`, `openAIVoiceID`, `xaiVoiceID`, `speechAccent`, or `speechStyle` changed, call `speechService.clearLastPlaybackResult()`.
- In `toggleSpeak`:
  - Pass `geminiModel: readerPreferences.geminiSpeechModel` and `voiceID: readerPreferences.selectedVoiceID(for: engine)` into `SpeechService` (which builds `SpeechSynthesisRequest` with those exact values).
- Bump fallback version strings in `currentAppVersion` / `currentAppBuildNumber` to `"0.46.0"` / `"46"`.

#### `SettingsSheet.swift`
1. **Left Sidebar (`providerSidebar`, `196pt` width)**:
   - Renders `AIProviderCategory.allCases` (`OFFICIAL` + `PROXY & CUSTOM`), each with quiet uppercase title + 1-line `category.chineseHint` in `.caption2.foregroundStyle(.tertiary)`.
2. **Right Detail Pane (`Models` tab)**:
   - **Model Card (`modelCard`)**:
     - Header: `"Model"` + quiet synced hint (e.g. `"已同步 36 个"` when cached) + trailing `"Sync"` button (fixed `13×13` spinner slot, triggers `fetchAvailableModels(autoOpenPicker: true)`).
     - **Combo Input Row**: `HStack(spacing: 6)` with editable `TextField` + always-visible bordered dropdown button **`Models ▾`** (opens `ModelPickerPopover` containing search bar, `官方推荐` section, `账号可用模型` section with relative sync time + Refresh action; auto-opens on `.onChange(of: viewModel.modelPickerOpenToken)`).
     - Curated recommended quick-pick chips remain directly below the input row for 1-click selection.
   - **Diagnostic Banner (`statusAndDiagnosticArea`)**:
     - If `failure.diagnostic?.suggestedModel` is non-nil (e.g., `deepseek-flash`), render a prominent teal-tinted button **`改用 \(suggested) 并重测`** calling `viewModel.applySuggestedModelAndRetest(suggested)` alongside `Activate Anyway`.
   - **Advanced Card (`advancedCard`)**:
     - `Base URL` remains editable with `Reset Default` when modified on non-custom presets.
     - `Protocol`:
       - If `!selectedPreset.allowsProtocolSelection`: render a clean **read-only** row showing `normalizedConfiguration.endpointKind.title` + quiet `预设已锁定` pill + 1-line `plainChineseDescription` (`.caption2.foregroundStyle(.secondary)`).
       - If `selectedPreset.allowsProtocolSelection` (`Custom`): render the interactive 3-option `Protocol` `Picker` + 1-line `viewModel.providerConfigurationDraft.endpointKind.plainChineseDescription` directly beneath it!
   - **Sticky Bottom Bar**:
     - Change left summary prefix from `"Active:"` to `"Explain:"` (e.g., `Explain: DeepSeek · deepseek-flash`) so users immediately see this controls reading explanations while `Voice` is independent.
3. **`Voice` Tab (`voiceTabContent`)**:
   - Top calm independence note card/strip: `"朗读语音独立于精讲模型：当前精讲使用 \(viewModel.activeSettingsFooterSummary)，可自由混搭任意语音引擎。"`
   - When `speechEngine == .gemini`:
     - Show `TTS Model` menu picker (`GeminiSpeechModel.allCases`: default `3.8 Flash Lite · 极速推荐`).
   - When `speechEngine` has a curated voice catalog (`.gemini`, `.openAI`, `.xaiGrok`):
     - Show explicit `Voice` menu picker (`SpeechVoiceOption.catalog(for:)` showing `Kore · 女声（沉稳清晰）`, `Charon · 男声（沉稳播音）`, etc.) ABOVE `Style` (`Natural` / `Storyteller` / `Coach`), making it unmistakably clear that Voice fixes the speaker gender/timbre and Style only adjusts tone!
   - In `SpeechAPIKeyBlock`:
     - When `isUsingSharedProviderSpeechKey`: display `"已自动共用 Models 中保存的 \(engine.title) Key（即使精讲切到其他厂商也照常可用）"`.
   - Directly beneath the `Test Voice` / `Audio Cache` row, render an **inline playback status banner** bound to `viewModel.speechService.lastPlaybackResult`:
     - `.online(..., fromCache: false)` → green tinted strip: `"已通过 \(engine.title) · \(model) · \(voice) 播放"` + `monospacedDigit()` `"· \(ms) ms"`
     - `.online(..., fromCache: true)` → green tinted strip: `"已从本地缓存即时播放 · \(voice)（如需测速可先点 Clear）"`
     - `.offlineFallback(_, offlineVoiceName, reason)` → warm amber strip with warning icon showing exact plain-Chinese `reason`!
     - `.offline(voiceName)` → subtle neutral strip: `"已通过 macOS 系统离线音（\(voiceName)）播放"`

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Update affected existing assertions (`providerPresetsProvideSafeConnectionDefaults`, `onlineSpeechSynthesisClientFormatsRequestsAndRedactsErrors`, `providerRegistryCoversAllPresetsRegionsAndHealsLegacyDeepSeek`, `lightweightConnectionPingSucceedsForResponsesChatAndReasoningModels`, `modelDiscoveryClientFetchesFiltersAndNormalizesModels`) to align with R88 defaults/categories, and write these **6 new deterministic TDD checks FIRST** (100% isolated temp directories, `InMemoryKeychainStore`, isolated `UserDefaults`, and `StubURLProtocol` — ZERO real Keychain, live Application Support, or live network calls):

1. `twoGroupRegistryUpdatesDefaultsLocksProtocolsAndHealsLegacyModels`:
   - Verifies `AIProviderCategory.allCases == [.official, .proxyAndCustom]`, all 11 preset IDs preserved, `official` has 8 providers and `proxyAndCustom` has `[openrouter, siliconflow, openai-compatible-custom]`.
   - Verifies updated defaults: OpenAI `gpt-6-luna`, DeepSeek `deepseek-flash` (without retired `deepseek-chat` in `recommendedModels`), Gemini `gemini-3.8-flash` (with `gemini-4-hydrogen`, `gemini-4-neon`, `gemini-4-carbon` in `recommendedModels`), Qwen `qwen3.6-flash`, OpenRouter `google/gemini-3.8-flash`, SiliconFlow `deepseek-ai/DeepSeek-V4.1-Flash`.
   - Verifies `allowsProtocolSelection == false` on all 10 non-custom presets and `true` ONLY on `.custom`, and every `AIEndpointKind` has a non-empty `plainChineseDescription`.
   - Verifies `AIProviderPreset.healLegacyConfiguration` auto-heals untouched `deepseek-v4-flash` / `deepseek-chat` → `deepseek-flash`, `gemini-2.5-flash` → `gemini-3.8-flash`, `gpt-4.1-mini` → `gpt-6-luna`, while preserving custom models (`deepseek-v4-pro`, `gemini-4-neon`, `gpt-6.2-sol`, `kimi-k2.6`).
2. `modelCatalogCachePersistsMatchesBaseURLAndRespectsTTL`:
   - Uses temp directory `FileStore` to save models for `kimi-moonshot` under China URL (`https://api.moonshot.cn/v1`), verifies reload hits with trailing-slash/case normalization, returns `nil` when queried with Global URL (`https://api.moonshot.ai/v1`), checks `isFresh` before/after 24h TTL, and verifies `clear(forPresetID:)` removes only that preset's entry.
3. `modelDiscoveryClientFiltersNonChatImageVideoAndLiveModels`:
   - Uses `StubURLProtocol` to verify `/models` filters out `imagen-4.0`, `veo-3.0`, `gemini-4-live`, `bge-reranker-large`, `flux-schnell`, `gpt-4o-transcribe`, and `tts-1` while keeping `gemini-3.8-flash`, `gemini-4-neon`, and `deepseek-flash`.
4. `unsupportedModel400DiagnosticClassifiesCorrectlyAndSuggestsDefaultModel`:
   - Verifies DeepSeek HTTP 400 `"The supported API model names are deepseek-flash, deepseek-v4-pro, but you passed DeepSeek-V4.1-Flash-1214."` classifies as `"模型名称不受支持或不存在 (400)"` (NOT protocol mismatch!), populates `diagnostic.suggestedModel == "deepseek-flash"`, and preserves redacted `rawDetail`.
   - Verifies `Custom` preset 400 model error has `suggestedModel == nil`.
5. `geminiSpeechUpgradesTo38FlashLiteAndDecouplesVoiceFromStyle`:
   - Uses `StubURLProtocol` to verify `.gemini` defaults to `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-lite-tts:generateContent` with `voiceName == "Kore"`, switching `geminiModel: .flash` targets `gemini-3.8-flash-tts`, and switching `style` across `.conversational` / `.warmNarrative` / `.crispCoach` with explicit `voiceID: "Charon"` ALWAYS sends `voiceName == "Charon"` (never silently switching gender!).
   - Verifies Gemini prompt stays concise (does NOT contain `"Speak ONLY the quoted text below"`).
6. `readerPreferencesVoiceFieldsDecodeLegacyJSONAndPreserveTypographyReset`:
   - Decodes legacy R86/R87 `ReaderPreferences` JSON missing `geminiSpeechModel` / `geminiVoiceID` / `openAIVoiceID` / `xaiVoiceID` and verifies safe defaults (`.flashLite`, `"Kore"`, `"coral"`, `"ara"`).
   - Verifies round-trip persistence, `hasCustomTypography == false` when only speech model/voice fields change, and `resetTypographyDefaults()` preserves all new speech model/voice fields while `Library.json` stays untouched.

---

## 4. Two-Batch Execution Plan + Headless Visual Aesthetic Gate (Hydrogen High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately and report if any compile/test failure repeats twice):

### Batch 1 — Core Registry, Persistent Model Cache, Diagnostics & Voice Engine Upgrades + All TDD Checks
1. Write/update all TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` first.
2. Implement Core layer:
   - New `Sources/NativeSpeakerCore/AIModelCatalogCache.swift`
   - `Sources/NativeSpeakerCore/AIClient.swift`
   - `Sources/NativeSpeakerCore/AIProviderPreset.swift`
   - `Sources/NativeSpeakerCore/AIModelDiscoveryClient.swift`
   - `Sources/NativeSpeakerCore/AIProviderDiagnostic.swift`
   - `Sources/NativeSpeakerCore/ReaderPreferences.swift`
   - `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift`
3. Run `swift build`, `swift run NativeSpeakerCoreChecks`, `swift run NativeSpeakerExplainQualityChecks`, `swift run NativeSpeakerSmokeTests` and confirm 100% green before starting Batch 2.

### Batch 2 — Settings & Voice UI, Auto-Sync ViewModel, Headless Visual Inspection, Packaging & Git Closure
1. Update `Sources/NativeSpeakerApp/SpeechService.swift`, `Sources/NativeSpeakerApp/ReaderViewModel.swift`, and `Sources/NativeSpeakerApp/SettingsSheet.swift`.
2. **Mandatory Headless Visual Aesthetic Gate**:
   - Render offscreen PNG snapshots of `SettingsSheet` (using isolated temp `FileStore` + `InMemoryKeychainStore` + stubbed `AIModelDiscoveryClientProtocol`, **ZERO real Keychain, live network, or production Application Support access!**) to `/tmp/nsr-r88-*.png` across **Light & Dark appearances** and **5 key states**:
     1. `Models` tab — `Gemini` selected showing 2-group sidebar (`OFFICIAL` / `PROXY & CUSTOM`), Combo Model field with `Models ▾`, latest Gemini 3.8 + Gemini 4 chips, and expanded `Advanced` showing locked read-only `Protocol`;
     2. `Models` tab — `DeepSeek` selected with simulated `DeepSeek-V4.1-Flash-1214` 400 error showing `"模型名称不受支持或不存在 (400)"` + 1-click `"改用 deepseek-flash 并重测"` button + redacted `Server detail`;
     3. `Models` tab — `Custom` selected with expanded `Advanced` showing interactive 3-option `Protocol` picker + plain-Chinese protocol explanation;
     4. `Voice` tab — `Gemini` selected showing Explain/Voice mix-and-match strip, `3.8 Flash Lite · 极速推荐` model selector, explicit gendered `Voice` selector (`Kore · 女声（沉稳清晰）`), shared-key badge, and inline online playback latency badge (`· 420 ms`);
     5. `Voice` tab — simulated offline fallback showing the warm amber inline fallback banner with plain-Chinese reason right beneath `Test Voice`.
   - Visually inspect every rendered PNG with `read_file` to confirm alignment, button grouping, spacing, Light/Dark contrast, Chinese wrapping, and zero clipping/truncation at `680pt` min width; fix any aesthetic flaws before packaging, then `rm -f /tmp/nsr-r88-*.png`.
3. Bump `Scripts/package-macos-app.sh` to `0.46.0` build `46`, update `STATE.md`, `Docs/maintenance-log.md`, `Docs/manual-app-smoke-test.md`, and `README.md` (confirm ZERO hardcoded user home directory paths in tracked docs!).
4. Run full verification, commit, tag `r88-settings-voice-clarity`, push, and rebuild desktop `.app`:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
git diff --check
```

After committing & tagging `r88-settings-voice-clarity` and pushing `main` + tags, rebuild and verify the desktop bundle so its timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```
