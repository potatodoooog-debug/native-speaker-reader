# R88 Settings & Voice Clarity Upgrade — Zero-Ambiguity Implementation Blueprint

- **Round**: R88 (`r88-settings-voice-clarity`)
- **App Version Target**: `0.46.0` build `46` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Swift Language & Tooling Guardrail**: Swift 6.0 strict concurrency + `.enableUpcomingFeature("ExistentialAny")` (`any Error`, `any KeychainStoring`, `any AIModelDiscoveryClientProtocol`, `Sendable`, `@MainActor`); zero third-party dependencies.
- **Visual Temperament & Frontend Craft Standard**:
  - Calm Native macOS Studio — English primary UI chrome aligned with the rest of MurMur Reader (`Models | Voice | General`, `Test & Activate`, `Done`), paired with concise plain-Chinese explanations at every user-facing decision point (sidebar group purpose, model sync/diagnostics, protocol usage, voice gender/style, and inline TTS fallback feedback).
  - **Strict Frontend Craft Guardrails (`make-interfaces-feel-better` + `emil-design-eng`)**:
    1. **Concentric Border Radii**: outer `SettingsCard` `12pt` (`padding: 12pt`), inner inputs/rows/status strips `8pt`, badges/pills `Capsule()`. Never nest equal radii with padding.
    2. **Visual Density & Copy Redline**: every inline Chinese helper line MUST stay **≤ 1 line (≤ 24 Chinese characters)** — zero multi-sentence manuals, zero stacked nested helper boxes. The `Voice` Explain/Voice independence note renders as a single quiet top strip (no heavy card border).
    3. **Motion Restraint & Tactile Feel**:
       - High-frequency provider sidebar switching: **instant content swap (0ms position shift)** with light `120ms easeOut` tint only.
       - Tactile button press: `scale(0.97)` on `.isPressed` (`120ms easeOut`, disabled when `accessibilityReduceMotion == true`).
       - Disclosure (`Advanced`) & status/diagnostic banners: short interruptible `easeOut(duration: 0.16)` (NEVER `easeIn`, NEVER `scale(0)`, NEVER `> 250ms`, strictly `nil` animation under `accessibilityReduceMotion`).
    4. **Zero Layout Shift on Async & Numeric States**: fixed-size spinner slots (`13×13` / `14×14`) inside `Sync`, `Test & Activate`, and `Test Voice`; `.monospacedDigit()` on EVERY dynamic number (`ms` latency, model counts, cache bytes, version/build).
    5. **Minimum Width & Hit-Area Discipline**: verified clean at `680pt` min width with single-line headers (`.layoutPriority(1)` + `.truncationMode(.tail)` / `.middle`), comfortable `minHeight: 32pt` sidebar rows, and zero overlapping hit areas.
- **Locked Product & Architecture Decisions (from `/grill-me` alignment)**:
  1. **Modular Settings Split (Long-Term Maintainability)**:
     - Break the 1,434-line `SettingsSheet.swift` monolith cleanly into 5 focused, single-responsibility files (`SettingsSheet.swift`, `SettingsModelsTab.swift`, `SettingsVoiceTab.swift`, `SettingsGeneralTab.swift`, `SettingsComponents.swift`) while preserving `SettingsSheet`'s exact public init signature (`viewModel`, `initialTab`, `manageSessionLifecycle`, `onCheckForUpdates`).
  2. **2-Group Sidebar & Clear Explain/Voice Independence**:
     - Consolidate the 3 sidebar groups (`PROVIDERS` / `ROUTERS` / `CUSTOM`) into **2 intuitive groups**: `OFFICIAL`（官方直连 · 用各平台官网 Key）and `PROXY & CUSTOM`（一 Key 聚合平台或自定义中转：含 `OpenRouter`、`SiliconFlow` + `Custom`），preserving all 11 existing preset IDs and per-preset Keychain slots (`api-key.<presetID>`) with zero migration loss.
     - Clearly distinguish **`Models` = 阅读精讲 & 追问** (`Explain:` sticky bar prefix) and **`Voice` = 朗读发音**, communicating that users can freely mix & match (e.g., Explain on `DeepSeek` + Voice on `Gemini` reusing `api-key.gemini`).
  3. **Data-Driven Late-2026 Models + Combo Model Picker + Persistent `/models` Auto-Sync (Chat & TTS)**:
     - Upgrade all preset default & recommended models to late-2026 verified API IDs (OpenAI `gpt-6-luna`, Gemini `gemini-3.8-flash` + Gemini 4 `gemini-4-hydrogen` / `gemini-4-neon` / `gemini-4-carbon`, DeepSeek `deepseek-flash` / `deepseek-v4-pro` removing retired `deepseek-chat`, Anthropic `claude-haiku-5-5` / `claude-sonnet-5-5` / `claude-opus-5-5`, Qwen `qwen3.6-flash` / `qwen3.6-plus` / `qwen4-max`, Kimi `kimi-k3.1-pro-highspeed` / `kimi-k3.1-pro` / `kimi-k3`, GLM `glm-5.3-flash` / `glm-5.3` / `glm-5.4`, MiniMax `MiniMax-M4-Highspeed` / `MiniMax-M4` / `MiniMax-M3.1-Flash`, OpenRouter `google/gemini-3.8-flash`, SiliconFlow `deepseek-ai/DeepSeek-V4.1-Flash`).
     - Make legacy model auto-healing **100% data-driven** via a declarative `deprecatedModelAliases: [String: String]` dictionary on each `AIProviderPreset` (no imperative `if deepSeek / if gemini` branching), automatically healing untouched deprecated defaults (`deepseek-v4-flash` / `deepseek-chat` → `deepseek-flash`, `gemini-2.5-flash` → `gemini-3.8-flash`, `gpt-4.1-mini` → `gpt-6-luna`) while keeping custom user models intact.
     - Upgrade the `Model` card to a **Combo Selector** (editable text field + always-clickable `Models ▾` dropdown popover merging `官方推荐` and `账号可用模型`) backed by persistent disk cache (`AIModelCatalogCache` at `DiscoveredModelsCache.json`, 24h TTL) + silent background auto-sync inside Settings for presets with saved keys + auto-open picker on manual `Sync` click.
     - Capture BOTH `chatModels` AND `ttsModels` from the SAME `GET /models` response (`AIModelDiscoveryCatalog`) so `Voice` automatically surfaces future Gemini/OpenAI TTS models (e.g. future `gemini-4-flash-tts`) with zero extra API calls!
     - Fix 400 unsupported-model diagnostics (`"supported API model names"`) to classify accurately as model-not-supported and offer a **1-click `"改用 <defaultModel> 并重测"`** recovery button in `SettingsModelsTab`.
  4. **Locked Protocol on Official/Router Presets + Plain-Chinese Protocol Guide on `Custom`**:
     - Official & Proxy presets lock `Protocol` as read-only in `Advanced` (showing `预设已锁定` + 1-line plain-Chinese explanation) so ordinary users cannot break Gemini/DeepSeek by picking an incompatible protocol.
     - Only `Custom` exposes the 3-option `Protocol` menu, paired with a 1-line plain-Chinese description of the selected protocol directly beneath it.
  5. **Open Data-Driven Low-Latency Voice (`gemini-3.8-flash-lite-tts`), Explicit Gendered Voices & Inline Feedback**:
     - Store open string-backed TTS model IDs (`geminiSpeechModelID: String`, `openAISpeechModelID: String`) backed by a declarative `SpeechModelOption` catalog (default `"gemini-3.8-flash-lite-tts"`, options `"gemini-3.8-flash-tts"`, `"gemini-2.5-flash-preview-tts"`, PLUS any live-discovered Gemini TTS models from `AIModelCatalogCache`) instead of a closed Swift enum — ensuring future TTS models never break decoding or require hardcoded enum updates.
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
1. `Sources/NativeSpeakerCore/AIModelCatalogCache.swift` — Disk-persisted `/models` catalog cache (`CachedModelCatalogEntry` with `baseURL`, `models`, `ttsModels`, `fetchedAt`, and `AIModelCatalogCache`) stored at `<FileStore.rootDirectory>/DiscoveredModelsCache.json`, keyed by `presetID` + normalized `baseURL`, with 24h freshness TTL and zero secret storage.

### New Files (`NativeSpeakerApp` — Modular Settings Split)
2. `Sources/NativeSpeakerApp/SettingsComponents.swift` — Shared concentric UI primitives (`SettingsCard`, `StatusBadgePill`, `SettingsKeyValueRow`, `SettingsTactileButtonStyle`, `SettingsChipFlowLayout`, `RegionCapsuleSwitcher`).
3. `Sources/NativeSpeakerApp/SettingsModelsTab.swift` — `Models` master-detail tab (2-group sidebar, provider header, API Key card, Combo Model Selector + `ModelPickerPopover`, inline diagnostic card with 1-click `改用 <model> 并重测`, read-only/editable `Advanced` card, sticky `Explain:` action bar).
4. `Sources/NativeSpeakerApp/SettingsVoiceTab.swift` — `Voice` tab (quiet 1-line Explain/Voice independence strip, Voice Engine picker, open TTS Model picker with curated + discovered models, explicit gendered Voice picker decoupled from Style, `SpeechAPIKeyBlock`, Accent/Speed, `Test Voice` + `Audio Cache`, inline `lastPlaybackResult` telemetry/fallback card).
5. `Sources/NativeSpeakerApp/SettingsGeneralTab.swift` — `General` tab (`Updates` and `Privacy` cards).

### Modified Code Files
6. `Sources/NativeSpeakerCore/AIClient.swift` — Update `AIProviderConfiguration.defaultOpenAI.model` (and `OpenAIResponsesClient.init` default) to `"gpt-6-luna"`, and add `public var plainChineseDescription: String` to `AIEndpointKind`.
7. `Sources/NativeSpeakerCore/AIProviderPreset.swift` — Simplify `AIProviderCategory` to 2 groups (`.official`, `.proxyAndCustom`) with `chineseHint`; update all preset default/recommended models to late-2026 IDs; add declarative `deprecatedModelAliases: [String: String]` & `allowsProtocolSelection: Bool`; make `healLegacyConfiguration(_:)` 100% data-driven from `deprecatedModelAliases`; refine plain-Chinese subtitles.
8. `Sources/NativeSpeakerCore/AIModelDiscoveryClient.swift` — Add `AIModelDiscoveryCatalog` (`chatModels: [String]`, `ttsModels: [String]`) and `fetchModelCatalog(configuration:apiKey:) async throws -> AIModelDiscoveryCatalog` (keeping `fetchModels(...)` returning `chatModels` via default protocol implementation for backwards compatibility); expand non-chat exclusions (`imagen`, `veo`, `aqa`, `rerank`, `bge-`, `flux`, `stable-diffusion`, `sora`, `transcribe`, `speech`, `live-`) while capturing valid `"tts"` models into `ttsModels`.
9. `Sources/NativeSpeakerCore/AIProviderDiagnostic.swift` — Add optional `public var suggestedModel: String? = nil` on `AIProviderDiagnostic`; expand Case C model-not-found detection to match `"supported api model"`, `"supported model"`, `"unsupported model"`, `"model is not supported"`, `"unknown_model"` with title `"模型名称不受支持或不存在 (\(statusCode))"`; populate `suggestedModel` when a non-custom preset's default model differs from the failing model.
10. `Sources/NativeSpeakerCore/ReaderPreferences.swift` — Add open declarative `SpeechModelOption` (with `catalog(for:)` and default constants `"gemini-3.8-flash-lite-tts"` / `"gpt-4o-mini-tts"`) and `SpeechVoiceOption` (`id`, `name`, `genderLabel`, `toneDescription`, `displayTitle` with curated catalogs for `.gemini`, `.openAI`, `.xaiGrok`); add backwards-compatible `geminiSpeechModelID`, `openAISpeechModelID`, `geminiVoiceID`, `openAIVoiceID`, `xaiVoiceID` fields on `ReaderPreferences` (strictly isolated from `hasCustomTypography` and `resetTypographyDefaults()`).
11. `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift` — Extend `SpeechSynthesisRequest` with `modelID: String? = nil` and `voiceID: String? = nil`; update `resolvedModelAndVoice(for:)` so model and voice resolve deterministically from open string IDs (defaulting to Gemini `"gemini-3.8-flash-lite-tts"` / `"Kore"`, OpenAI `"gpt-4o-mini-tts"` / `"coral"`, xAI `"xai-tts"` / `"ara"`) and NEVER flip gender on `style` change; update `synthesizeGemini` to call `models/\(resolvedModel):generateContent` with concise anti-drift prompt and `15s` default timeout; wire `openAISpeechModelID` cleanly in `synthesizeOpenAICompatible`.
12. `Sources/NativeSpeakerApp/SpeechService.swift` — Add `SpeechPlaybackResult` enum (`.online`, `.offlineFallback`, `.offline`), `@Published private(set) var lastPlaybackResult: SpeechPlaybackResult?`, `clearLastPlaybackResult()`, wall-clock latency measurement around `client.synthesize(...)`, and plain-Chinese `fallbackReasonMessage(for:engine:offlineVoiceName:)`.
13. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Inject `AIModelCatalogCache(fileStore: fileStore)`; load cached chat & TTS models into `discoveredModelsByPresetID`, `discoveredTTSModelsByPresetID`, and `discoveredModelsFetchedAtByPresetID`; add silent 24h `autoSyncModelsIfNeeded(for:)` (strictly inside Settings when preset has a saved key and cache is missing/stale); update `fetchAvailableModels(autoOpenPicker: Bool = true, silentOnError: Bool = false)` to persist both chat & TTS lists to `AIModelCatalogCache` and emit `modelPickerOpenToken = UUID()` on manual sync; add `applySuggestedModelAndRetest(_ model: String)` and `availableSpeechModels(for engine: SpeechEngineKind) -> [SpeechModelOption]`; update `toggleSpeak` to pass `modelID` & `voiceID` and clear stale voice feedback on speech preference changes; bump fallback version to `"0.46.0"` / `"46"`.
14. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Slim down into the clean 3-tab window shell (`SettingsTab`, top bar, lifecycle hooks, routing to `SettingsModelsTab`, `SettingsVoiceTab`, `SettingsGeneralTab`).
15. `Scripts/package-macos-app.sh` — Bump `VERSION="0.46.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-46}"`.
16. `Sources/NativeSpeakerCoreChecks/main.swift` — Update assertions impacted by R88 defaults/categories and add **6 new deterministic TDD checks** covering all R88 contracts.

### Modified Documentation Files (Lightweight Cadence)
17. `STATE.md` — Update snapshot to R88 (`0.46.0` build `46`, tag `r88-settings-voice-clarity`).
18. `Docs/maintenance-log.md` — Prepend concise R88 log entry.
19. `Docs/manual-app-smoke-test.md` — Update Settings & Voice verification steps for R88.
20. `README.md` — Update version (`0.46.0` build `46`), AI Provider Settings, and Voice TTS model/voice notes.

---

## 2. Interface Contracts & Exact Behavior

### Component 1: Persistent `/models` Catalog Cache (`Sources/NativeSpeakerCore/AIModelCatalogCache.swift`)

```swift
public struct CachedModelCatalogEntry: Codable, Equatable, Sendable {
    public var baseURL: String
    public var models: [String]
    public var ttsModels: [String]
    public var fetchedAt: Date

    public init(
        baseURL: String,
        models: [String],
        ttsModels: [String] = [],
        fetchedAt: Date = Date()
    ) { ... }
}

public struct AIModelCatalogCache: Sendable {
    public static let defaultTTL: TimeInterval = 24 * 60 * 60
    public let fileURL: URL

    public init(fileURL: URL)
    public init(fileStore: FileStore = .applicationSupportStore())

    public func loadAll() -> [String: CachedModelCatalogEntry]
    public func entry(forPresetID presetID: String, baseURL: String) -> CachedModelCatalogEntry?
    public func isFresh(entry: CachedModelCatalogEntry, ttl: TimeInterval = defaultTTL, now: Date = Date()) -> Bool
    public func save(
        models: [String],
        ttsModels: [String] = [],
        forPresetID presetID: String,
        baseURL: String,
        fetchedAt: Date = Date()
    )
    public func clear(forPresetID presetID: String)
}
```

- **Backwards-compatible decoding**: `CachedModelCatalogEntry.init(from:)` decodes `ttsModels` via `decodeIfPresent(...) ?? []`.
- **Base URL matching rule**: normalize `baseURL` via `trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()`. `entry(forPresetID:baseURL:)` returns `nil` if `entry.baseURL` does not match the normalized target `baseURL` (prevents `China` ↔ `Global` region switches from showing stale models from the other endpoint).
- **Atomic writes & zero secrets**: write JSON via `.atomic`, creating parent directories automatically; return `[:]` on missing/corrupt files; NEVER store API keys, headers, or error bodies.

---

### Component 2: 2-Group Declarative Registry, Data-Driven Healing & Protocol Lock (`AIProviderPreset.swift`, `AIClient.swift`)

#### `AIEndpointKind.plainChineseDescription` (`AIClient.swift`)
```swift
public var plainChineseDescription: String {
    switch self {
    case .chatCompletions:
        "通用标准协议（DeepSeek / Gemini / 绝大多数中转站）"
    case .responses:
        "OpenAI 官方新一代协议（仅 OpenAI 及支持代理）"
    case .anthropicMessages:
        "Claude 原生协议（仅 Anthropic 或 /v1/messages 中转）"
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

#### Declarative `deprecatedModelAliases` & `allowsProtocolSelection` (`AIProviderPreset.swift`)
- Add stored property `public let deprecatedModelAliases: [String: String]` (default `[:]`) to `AIProviderPreset`.
- Add computed property `public var allowsProtocolSelection: Bool { requiresManualConnectionDetails }`.
- Data-driven `healLegacyConfiguration(_:)`:
  ```swift
  public static func healLegacyConfiguration(_ configuration: AIProviderConfiguration) -> AIProviderConfiguration {
      var copy = configuration.normalized
      let preset = matchingPreset(for: copy)
      let trimmedModel = copy.model.trimmingCharacters(in: .whitespacesAndNewlines)
      if let replacement = preset.deprecatedModelAliases[trimmedModel] {
          copy.model = replacement
      }
      return copy
  }
  ```

#### Updated 11-Preset Registry (Preserving Exact Preset IDs & Order)
| ID | Category | Default Model | Recommended Models (`id`, `label`) | `deprecatedModelAliases` | Plain-Chinese Subtitle (≤ 24 chars) |
|---|---|---|---|---|---|
| `openai` | `.official` | `gpt-6-luna` | `gpt-6-luna` (`Fast`), `gpt-6.2-sol` (`Balanced`), `gpt-6.3-astra` (`Flagship`) | `["gpt-4.1-mini": "gpt-6-luna"]` | `OpenAI 官方直连 · Key 可与 Voice 共用` |
| `deepseek` | `.official` | `deepseek-flash` | `deepseek-flash` (`Fast · V4.1`), `deepseek-v4-pro` (`Pro`) | `["deepseek-v4-flash": "deepseek-flash", "deepseek-chat": "deepseek-flash"]` | `DeepSeek 官方直连 · 高性价比精讲主力` |
| `gemini` | `.official` | `gemini-3.8-flash` | `gemini-3.8-flash` (`Fast`), `gemini-4-hydrogen` (`G4 Fast`), `gemini-4-neon` (`G4 Balanced`), `gemini-4-carbon` (`G4 Pro`) | `["gemini-2.5-flash": "gemini-3.8-flash"]` | `Google AI Studio 直连 · Key 可与 Voice 共用` |
| `anthropic` | `.official` | `claude-haiku-5-5` | `claude-haiku-5-5` (`Fast`), `claude-sonnet-5-5` (`Balanced`), `claude-opus-5-5` (`Flagship`) | `[:]` | `Anthropic 官方原生接口 · Claude 系列` |
| `kimi-moonshot` | `.official` | `kimi-k3.1-pro-highspeed` | `kimi-k3.1-pro-highspeed` (`Fast`), `kimi-k3.1-pro` (`Pro`), `kimi-k3` (`Standard`) | `[:]` | `Kimi 官方直连 · 支持国内/海外节点切换` |
| `qwen-dashscope` | `.official` | `qwen3.6-flash` | `qwen3.6-flash` (`Fast`), `qwen3.6-plus` (`Balanced`), `qwen4-max` (`Flagship`) | `[:]` | `阿里云百炼官方直连 · 支持国内/海外节点` |
| `glm-zhipu` | `.official` | `glm-5.3-flash` | `glm-5.3-flash` (`Fast`), `glm-5.3` (`Pro`), `glm-5.4` (`New`) | `[:]` | `智谱 GLM / Z.ai 直连 · 支持国内/海外节点` |
| `minimax` | `.official` | `MiniMax-M4-Highspeed` | `MiniMax-M4-Highspeed` (`Fast`), `MiniMax-M4` (`Pro`), `MiniMax-M3.1-Flash` (`Lite`) | `[:]` | `MiniMax 官方直连 · 支持国内/海外节点` |
| `openrouter` | `.proxyAndCustom` | `google/gemini-3.8-flash` | `google/gemini-3.8-flash` (`Fast`), `anthropic/claude-sonnet-5.5` (`Quality`), `deepseek/deepseek-v4-pro-0813` (`DeepSeek`) | `[:]` | `多模型聚合平台 · 一张 Key 用多家模型` |
| `siliconflow` | `.proxyAndCustom` | `deepseek-ai/DeepSeek-V4.1-Flash` | `deepseek-ai/DeepSeek-V4.1-Flash` (`Fast`), `deepseek-ai/DeepSeek-V4-Pro` (`Pro`), `Qwen/Qwen3-32B` (`Qwen`) | `[:]` | `硅基流动聚合平台 · 支持国内/海外节点` |
| `openai-compatible-custom` | `.proxyAndCustom` | `""` | `[]` | `[:]` | `手动接入中转站、内网网关或本地 Ollama` |

---

### Component 3: Dual Chat+TTS `/models` Discovery & Unsupported-Model Diagnostics (`AIModelDiscoveryClient.swift`, `AIProviderDiagnostic.swift`)

#### `AIModelDiscoveryCatalog` (`AIModelDiscoveryClient.swift`)
```swift
public struct AIModelDiscoveryCatalog: Equatable, Sendable {
    public var chatModels: [String]
    public var ttsModels: [String]

    public init(chatModels: [String], ttsModels: [String] = []) {
        self.chatModels = chatModels
        self.ttsModels = ttsModels
    }
}

public protocol AIModelDiscoveryClientProtocol: Sendable {
    func fetchModels(configuration: AIProviderConfiguration, apiKey: String) async throws -> [String]
    func fetchModelCatalog(configuration: AIProviderConfiguration, apiKey: String) async throws -> AIModelDiscoveryCatalog
}

public extension AIModelDiscoveryClientProtocol {
    func fetchModelCatalog(configuration: AIProviderConfiguration, apiKey: String) async throws -> AIModelDiscoveryCatalog {
        let models = try await fetchModels(configuration: configuration, apiKey: apiKey)
        return AIModelDiscoveryCatalog(chatModels: models, ttsModels: [])
    }
}
```
- `AIModelDiscoveryClient.fetchModelCatalog` parses ONE `GET /models` response into:
  - `chatModels`: strips `"models/"` prefix on `googleapis.com` hosts, deduplicates, filters out non-chat patterns (`embedding`, `whisper`, `tts`, `dall-e`, `moderation`, `babbage-002`, `davinci-002`, `audio-preview`, `realtime`, `imagen`, `veo`, `aqa`, `rerank`, `bge-`, `flux`, `stable-diffusion`, `sora`, `transcribe`, `speech`, `live-`), and prioritizes `preset.recommendedModels`.
  - `ttsModels`: extracts deduplicated IDs whose lowercased name contains `"tts"` (excluding `"embedding"`/`"whisper"`/`"realtime"`/`"live-"`), prioritized against `SpeechModelOption.catalog(...)` order so future TTS drops (like `gemini-4-flash-tts`) appear automatically!
- `fetchModels(configuration:apiKey:)` simply returns `try await fetchModelCatalog(configuration: configuration, apiKey: apiKey).chatModels`.

#### `AIProviderDiagnostic` (`AIProviderDiagnostic.swift`)
- Add `public var suggestedModel: String?` (default `nil`).
- In `requestFailedDiagnostic`, Case C triggers when `statusCode == 404` OR `normalizedMessage` contains any of:
  `"model not exist"`, `"does not exist"`, `"unknown model"`, `"unknown_model"`, `"model_not_found"`, `"not found"`, `"invalid model"`, `"supported api model"`, `"supported model"`, `"unsupported model"`, `"model is not supported"`.
- Title: `"模型名称不受支持或不存在 (\(statusCode))"`.
- Summary: `"\(providerName) 不支持模型「\(configuration.model)」，或接口路径有误。"`.
- When `!preset.requiresManualConnectionDetails && !preset.configuration.model.isEmpty && configuration.model != preset.configuration.model`:
  - Set `suggestedModel = preset.configuration.model`.
  - Put `"官方推荐模型为「\(preset.configuration.model)」，可点击上方按钮一键切换并重测。"` as the first suggestion.

---

### Component 4: Open Data-Driven Low-Latency Voice & Explicit Gendered Voices (`ReaderPreferences.swift`, `SpeechSynthesisClient.swift`, `SpeechService.swift`)

#### Declarative `SpeechModelOption` & `SpeechVoiceOption` (`ReaderPreferences.swift`)
```swift
public struct SpeechModelOption: Identifiable, Equatable, Sendable {
    public static let defaultGeminiModelID = "gemini-3.8-flash-lite-tts"
    public static let defaultOpenAIModelID = "gpt-4o-mini-tts"

    public let id: String
    public let title: String
    public let isDiscovered: Bool

    public init(id: String, title: String? = nil, isDiscovered: Bool = false) {
        self.id = id
        self.title = title ?? id
        self.isDiscovered = isDiscovered
    }

    public static func catalog(for engine: SpeechEngineKind) -> [SpeechModelOption]
}

public struct SpeechVoiceOption: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let genderLabel: String
    public let toneDescription: String

    public var displayTitle: String {
        "\(name) · \(genderLabel)（\(toneDescription)）"
    }

    public static func catalog(for engine: SpeechEngineKind) -> [SpeechVoiceOption]
}
```
- **Declarative Speech Model Catalogs**:
  - `.gemini`:
    1. `"gemini-3.8-flash-lite-tts"` — `"3.8 Flash Lite · 极速推荐"` *(default)*
    2. `"gemini-3.8-flash-tts"` — `"3.8 Flash · 高质感"`
    3. `"gemini-2.5-flash-preview-tts"` — `"2.5 Preview · 旧版兼容"`
  - `.openAI`:
    1. `"gpt-4o-mini-tts"` — `"GPT-4o Mini TTS · 默认推荐"` *(default)*
    2. `"tts-1-hd"` — `"TTS-1 HD · 高清"`
    3. `"tts-1"` — `"TTS-1 · 极速"`
- **Declarative Gendered Voice Catalogs**:
  - `.gemini`: `Kore` 女声（沉稳清晰，默认）, `Aoede` 女声（自然松弛）, `Zephyr` 女声（明快清亮）, `Charon` 男声（沉稳播音）, `Puck` 男声（轻快活力）, `Fenrir` 男声（富有张力）.
  - `.openAI`: `coral` 女声（自然温暖，默认）, `sage` 女声（知性平静）, `shimmer` 女声（柔和清脆）, `alloy` 中性（清晰标准）, `ash` 男声（沉稳自然）, `onyx` 男声（低沉醇厚）.
  - `.xaiGrok`: `ara` 女声（温暖自然，默认）, `eve` 女声（清晰活力）, `sal` 中性（沉稳叙述）, `rex` 男声（专业明朗）.
- **`ReaderPreferences` additions (100% backwards-compatible `Codable` & typography-isolated)**:
  - `public var geminiSpeechModelID: String = SpeechModelOption.defaultGeminiModelID`
  - `public var openAISpeechModelID: String = SpeechModelOption.defaultOpenAIModelID`
  - `public var geminiVoiceID: String = "Kore"`
  - `public var openAIVoiceID: String = "coral"`
  - `public var xaiVoiceID: String = "ara"`
  - Helpers:
    - `public func selectedSpeechModelID(for engine: SpeechEngineKind) -> String?` (trimmed non-empty value or engine default for `.gemini`/`.openAI`; `nil` otherwise)
    - `public func selectedVoiceID(for engine: SpeechEngineKind) -> String?` (trimmed non-empty value or engine default for `.gemini`/`.openAI`/`.xaiGrok`; `nil` otherwise)
  - Update `SpeechEngineKind.gemini.subtitle` to `"Gemini 3.8 Flash TTS · 极速清晰，可复用 Models 的 Gemini Key"`.
  - `hasCustomTypography` and `resetTypographyDefaults()` MUST ignore all speech model/voice fields!

#### `OnlineSpeechSynthesisClient` (`SpeechSynthesisClient.swift`)
- Extend `SpeechSynthesisRequest` with optional `modelID: String? = nil` and `voiceID: String? = nil`.
- Tighten `defaultTimeoutInterval` from `20` to `15` seconds.
- `resolvedModelAndVoice(for request:)`:
  - `.gemini`: `(nonEmpty(request.modelID) ?? SpeechModelOption.defaultGeminiModelID, nonEmpty(request.voiceID) ?? "Kore")`
  - `.openAI`: `(nonEmpty(request.modelID) ?? SpeechModelOption.defaultOpenAIModelID, nonEmpty(request.voiceID) ?? "coral")`
  - `.xaiGrok`: `("xai-tts", nonEmpty(request.voiceID) ?? "ara")`
  - `.custom`: `(custom.model, custom.voice)`
  - `.systemOffline`: `("system-offline", request.accent.languageCode)`
  - **CRITICAL INVARIANT**: changing `request.style` (`Natural` / `Storyteller` / `Coach`) MUST NEVER change the resolved `voice`!
- **Concise Anti-Drift Gemini Endpoint & Prompt (`synthesizeGemini`)**:
  - Safely percent-encode `resolvedModel` in `https://generativelanguage.googleapis.com/v1beta/models/\(encodedModel):generateContent` (rejecting empty/invalid model strings with `.invalidConfiguration`).
  - Short single-line director cue without wrapping quotes around `text`:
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
- `synthesizeOpenAICompatible`: use `resolved.model` (instead of hardcoded `"gpt-4o-mini-tts"`) and only attach `instructions` when `model.lowercased().contains("gpt-4o")` (since `tts-1`/`tts-1-hd` do not require `instructions`).

#### `SpeechService` Telemetry & Plain-Chinese Fallback (`SpeechService.swift`)
```swift
enum SpeechPlaybackResult: Equatable {
    case online(engine: SpeechEngineKind, model: String, voice: String, latencyMilliseconds: Int?, fromCache: Bool)
    case offlineFallback(engine: SpeechEngineKind, offlineVoiceName: String, reason: String)
    case offline(voiceName: String)
}
```
- Add `@Published private(set) var lastPlaybackResult: SpeechPlaybackResult?` and `func clearLastPlaybackResult()`.
- Measure wall-clock elapsed ms around `try await client.synthesize(...)` (`max(1, Int(Date().timeIntervalSince(startedAt) * 1000))`).
- Update `lastPlaybackResult` cleanly on pure offline, cache hit, live online success, and fallback; output plain-Chinese `fallbackReasonMessage(for:engine:offlineVoiceName:)` distinguishing missing key, `401/403`, `404` (suggesting trying another TTS model), `429`, HTTP error (redacted), and timeout/network failure.

---

### Component 5: `ReaderViewModel` & Modular 5-File Settings UI

#### `ReaderViewModel.swift`
- Add `private let modelCatalogCache: AIModelCatalogCache` (default `AIModelCatalogCache(fileStore: fileStore)`).
- Add `@Published private(set) var discoveredTTSModelsByPresetID: [String: [String]] = [:]`, `@Published private(set) var discoveredModelsFetchedAtByPresetID: [String: Date] = [:]`, and `@Published private(set) var modelPickerOpenToken = UUID()`.
- On `beginSettingsSession()` and `selectSettingsProviderPreset(_:)`:
  - Hydrate cached `chatModels` & `ttsModels` for the selected preset (and hydrate `gemini`/`openai` cached `ttsModels` so `Voice` tab sees discovered TTS models immediately!).
  - If the selected preset has a saved key in Keychain and its cache entry is missing or stale (`!modelCatalogCache.isFresh(entry:)`), silently trigger `fetchAvailableModels(autoOpenPicker: false, silentOnError: true)` (never run on app cold start — ONLY inside Settings; properly cancelled on preset switch or sheet close via `modelFetchGeneration`).
- On manual `Sync` click (`fetchAvailableModels(autoOpenPicker: true, silentOnError: false)`):
  - Calls `modelDiscoveryClient.fetchModelCatalog(configuration: draftConfig, apiKey: resolvedKey)`, persists both `chatModels` and `ttsModels` to `AIModelCatalogCache`, updates published dictionaries, sets `modelDiscoveryMessage = "已同步 \(catalog.chatModels.count) 个模型"`, and triggers `modelPickerOpenToken = UUID()` on non-empty result so `SettingsModelsTab` auto-opens `ModelPickerPopover`!
- Add `func applySuggestedModelAndRetest(_ model: String)` and `func availableSpeechModels(for engine: SpeechEngineKind) -> [SpeechModelOption]` (merges `SpeechModelOption.catalog(for: engine)` with any extra live-discovered `ttsModels` from `discoveredTTSModelsByPresetID` without duplicates, preserving any currently selected custom model ID).
- Clear `speechService.clearLastPlaybackResult()` whenever speech engine/model/voice/accent/style changes in `readerPreferences` `didSet`.
- Pass `modelID: readerPreferences.selectedSpeechModelID(for: engine)` and `voiceID: readerPreferences.selectedVoiceID(for: engine)` through `SpeechService.toggleSpeak`.
- Bump fallback version strings to `"0.46.0"` / `"46"`.

#### Modular 5-File Settings UI (`SettingsSheet.swift` + 4 sibling files)
1. **`SettingsSheet.swift`**: top segmented bar (`Models | Voice | General`), `Done` button, lifecycle (`beginSettingsSession` / `cancelSettingsEdits` / `stopSettingsSample`), minimum size `680×540` / ideal `720×640`.
2. **`SettingsModelsTab.swift`**:
   - Left sidebar (`196pt`): 2 groups (`OFFICIAL` + `PROXY & CUSTOM`), each with uppercase title + 1-line `category.chineseHint`, zero position animation on switch.
   - Model card: `"Model"` + quiet synced count + fixed-width `"Sync"` button; Combo input row (`TextField` + always-clickable `"Models ▾"` popover button auto-opening on `modelPickerOpenToken`); unified `ModelPickerPopover` (`width: 310`) with search bar, `官方推荐` section, and `账号可用模型` section with relative sync timestamp + inline refresh; compact recommended quick-pick capsules below.
   - Diagnostic banner: shows `改用 \(suggested) 并重测` prominent teal button whenever `diagnostic.suggestedModel != nil`.
   - `Advanced` card: `Base URL` + `Reset Default`; `Protocol` is **read-only locked** (`预设已锁定` badge + 1-line `plainChineseDescription`) when `!selectedPreset.allowsProtocolSelection`, and an **interactive 3-option menu + 1-line `plainChineseDescription`** ONLY when `selectedPreset.allowsProtocolSelection` (`Custom`).
   - Sticky bottom bar: prefix `"Explain:"` (e.g., `Explain: DeepSeek · deepseek-flash`).
3. **`SettingsVoiceTab.swift`**:
   - Top quiet 1-line strip (NO heavy border): `"朗读独立于精讲 · 当前精讲：\(viewModel.activeSettingsFooterSummary)"`.
   - `Voice Engine` picker + 1-line subtitle.
   - When `speechEngine == .gemini || speechEngine == .openAI`: `TTS Model` picker listing `viewModel.availableSpeechModels(for: engine)` (curated + any auto-discovered TTS models).
   - When `!SpeechVoiceOption.catalog(for: engine).isEmpty`: explicit `Voice` picker showing gender & tone (`Kore · 女声（沉稳清晰）`, `Charon · 男声（沉稳播音）`, etc.) ABOVE `Style` (`Natural` / `Storyteller` / `Coach`), keeping voice gender 100% locked across style changes.
   - `SpeechAPIKeyBlock`: shared-key message reads `"已共用 Models 中的 \(engine.title) Key（精讲切其他厂商仍可用）"`.
   - Directly beneath `Test Voice` / `Audio Cache`: inline `lastPlaybackResult` status strip (green with `monospacedDigit()` latency ms for online; green for cache hit; warm amber with exact Chinese fallback reason & fallback voice name for offline fallback; quiet neutral for System Offline).
4. **`SettingsGeneralTab.swift`**: `Updates` (`0.46.0 (build 46)`) and `Privacy` cards.
5. **`SettingsComponents.swift`**: shared `SettingsCard` (`12pt` radius, `12pt` padding), `StatusBadgePill`, `SettingsKeyValueRow`, `SettingsTactileButtonStyle` (`scale(0.97)` + Reduce Motion parity), `SettingsChipFlowLayout`, `RegionCapsuleSwitcher`.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Update affected existing assertions (`providerPresetsProvideSafeConnectionDefaults`, `onlineSpeechSynthesisClientFormatsRequestsAndRedactsErrors`, `providerRegistryCoversAllPresetsRegionsAndHealsLegacyDeepSeek`, `lightweightConnectionPingSucceedsForResponsesChatAndReasoningModels`, `modelDiscoveryClientFetchesFiltersAndNormalizesModels`) to match R88 defaults/categories, and write these **6 new deterministic TDD checks FIRST** (100% isolated temp directories, `InMemoryKeychainStore`, isolated `UserDefaults`, and `StubURLProtocol` — ZERO real Keychain, live Application Support, or live network calls):

1. `twoGroupRegistryUpdatesDefaultsLocksProtocolsAndHealsDataDrivenAliases`:
   - Verifies `AIProviderCategory.allCases == [.official, .proxyAndCustom]`, all 11 preset IDs preserved, `.official` has 8 providers and `.proxyAndCustom` has `["openrouter", "siliconflow", "openai-compatible-custom"]`.
   - Verifies updated defaults: OpenAI `gpt-6-luna`, DeepSeek `deepseek-flash` (and retired `deepseek-chat` absent from `recommendedModels`), Gemini `gemini-3.8-flash` (with `gemini-4-hydrogen`, `gemini-4-neon`, `gemini-4-carbon` in `recommendedModels`), Qwen `qwen3.6-flash`, OpenRouter `google/gemini-3.8-flash`, SiliconFlow `deepseek-ai/DeepSeek-V4.1-Flash`.
   - Verifies `allowsProtocolSelection == false` on all 10 non-custom presets and `true` ONLY on `.custom`, and every `AIEndpointKind` has non-empty `plainChineseDescription`.
   - Verifies declarative `deprecatedModelAliases` heals untouched `deepseek-v4-flash` / `deepseek-chat` → `deepseek-flash`, `gemini-2.5-flash` → `gemini-3.8-flash`, `gpt-4.1-mini` → `gpt-6-luna`, while preserving custom models (`deepseek-v4-pro`, `gemini-4-neon`, `gpt-6.2-sol`, `kimi-k2.6`).
2. `modelCatalogCachePersistsChatAndTTSModelsMatchesBaseURLAndRespectsTTL`:
   - Uses temp directory `FileStore` to save both `models` and `ttsModels` for `gemini` / `kimi-moonshot`, verifies reload hits with trailing-slash/case normalization, returns `nil` when queried with a different region `baseURL`, verifies `isFresh` before/after 24h TTL, verifies legacy JSON without `ttsModels` decodes cleanly, and verifies `clear(forPresetID:)` removes only that preset.
3. `modelDiscoveryClientSplitsChatAndTTSAndFiltersImageVideoLiveModels`:
   - Uses `StubURLProtocol` on Gemini `/models` returning `models/gemini-3.8-flash`, `models/gemini-4-neon`, `models/gemini-3.8-flash-lite-tts`, `models/gemini-4-flash-tts`, `models/gemini-4-live`, `models/imagen-4.0`, `models/veo-3.0`, `models/text-embedding-004` — asserts `chatModels` keeps ONLY `["gemini-3.8-flash", "gemini-4-neon"]` and `ttsModels` captures `["gemini-3.8-flash-lite-tts", "gemini-4-flash-tts"]`.
4. `unsupportedModel400DiagnosticClassifiesCorrectlyAndSuggestsDefaultModel`:
   - Verifies DeepSeek HTTP 400 `"The supported API model names are deepseek-flash, deepseek-v4-pro, but you passed DeepSeek-V4.1-Flash-1214."` classifies as `"模型名称不受支持或不存在 (400)"` (NOT protocol mismatch!), sets `diagnostic.suggestedModel == "deepseek-flash"`, and preserves redacted `rawDetail`.
   - Verifies `Custom` preset 400 model error has `suggestedModel == nil`.
5. `openSpeechModelAndVoiceDecoupleGenderFromStyleAndTargetGemini38FlashLite`:
   - Uses `StubURLProtocol` to verify `.gemini` defaults to `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-lite-tts:generateContent` with `voiceName == "Kore"`, passing open string `modelID: "gemini-4-flash-tts"` routes to `models/gemini-4-flash-tts:generateContent`, and switching `style` across `.conversational` / `.warmNarrative` / `.crispCoach` with `voiceID: "Charon"` ALWAYS sends `voiceName == "Charon"` (never silently flipping gender!).
   - Verifies Gemini prompt omits `"Speak ONLY the quoted text below"` and OpenAI `tts-1` omits `instructions` while `gpt-4o-mini-tts` includes them.
6. `readerPreferencesOpenSpeechFieldsDecodeLegacyJSONAndPreserveTypographyReset`:
   - Decodes legacy R86/R87 `ReaderPreferences` JSON missing `geminiSpeechModelID` / `openAISpeechModelID` / `geminiVoiceID` / `openAIVoiceID` / `xaiVoiceID` and verifies safe defaults (`"gemini-3.8-flash-lite-tts"`, `"gpt-4o-mini-tts"`, `"Kore"`, `"coral"`, `"ara"`).
   - Verifies round-trip persistence of arbitrary future model ID strings (e.g. `"gemini-4-flash-tts"`), confirms `hasCustomTypography == false` when only speech fields change, and confirms `resetTypographyDefaults()` preserves all speech fields while `Library.json` stays 8-field untouched.

---

## 4. Two-Batch Execution Plan + Headless Visual Aesthetic Gate (Hydrogen High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately and report if any compile/test failure repeats twice):

### Batch 1 — Core Data-Driven Registry, Persistent Chat+TTS Model Cache, Diagnostics & Voice Upgrades + All TDD Checks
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

### Batch 2 — Modular 5-File Settings UI, Auto-Sync ViewModel, Headless Visual Aesthetic Gate, Packaging & Git Closure
1. Update `Sources/NativeSpeakerApp/SpeechService.swift` and `Sources/NativeSpeakerApp/ReaderViewModel.swift`.
2. Split and implement the modular Settings views:
   - `Sources/NativeSpeakerApp/SettingsComponents.swift`
   - `Sources/NativeSpeakerApp/SettingsModelsTab.swift`
   - `Sources/NativeSpeakerApp/SettingsVoiceTab.swift`
   - `Sources/NativeSpeakerApp/SettingsGeneralTab.swift`
   - `Sources/NativeSpeakerApp/SettingsSheet.swift`
3. **Mandatory Headless Visual Aesthetic Gate**:
   - Render offscreen PNG snapshots of `SettingsSheet` at **`680×560`** (minimum width stress test!) using isolated temp `FileStore` + `InMemoryKeychainStore` + stubbed `AIModelDiscoveryClientProtocol` (**ZERO real Keychain, live network, or production Application Support access!**) to `/tmp/nsr-r88-*.png` across **Light & Dark appearances** and **5 key states**:
     1. `Models` tab — `Gemini` selected showing 2-group sidebar (`OFFICIAL` / `PROXY & CUSTOM`), Combo Model field with `Models ▾`, latest Gemini 3.8 + Gemini 4 chips, and expanded `Advanced` showing locked read-only `Protocol`;
     2. `Models` tab — `DeepSeek` selected with simulated `DeepSeek-V4.1-Flash-1214` 400 error showing `"模型名称不受支持或不存在 (400)"` + 1-click `"改用 deepseek-flash 并重测"` button + redacted `Server detail`;
     3. `Models` tab — `Custom` selected with expanded `Advanced` showing interactive 3-option `Protocol` picker + 1-line plain-Chinese protocol explanation;
     4. `Voice` tab — `Gemini` selected showing quiet 1-line Explain/Voice independence strip, `3.8 Flash Lite · 极速推荐` TTS model selector, explicit gendered `Voice` selector (`Kore · 女声（沉稳清晰）`), shared-key notice, and inline green playback latency strip (`· 420 ms`);
     5. `Voice` tab — simulated offline fallback showing the warm amber inline fallback strip with plain-Chinese reason right beneath `Test Voice`.
   - Visually inspect EVERY rendered PNG with `read_file` against the Frontend Craft Guardrails (concentric `12/8` radii, ≤ 1-line Chinese copy restraint, alignment, contrast, zero truncation/clipping at `680pt`, crisp spacing), fix any flaw before packaging, then `rm -f /tmp/nsr-r88-*.png`.
4. Bump `Scripts/package-macos-app.sh` to `0.46.0` build `46`, update `STATE.md`, `Docs/maintenance-log.md`, `Docs/manual-app-smoke-test.md`, and `README.md` (confirm ZERO hardcoded user home directory paths in tracked docs!).
5. Run full verification, commit, tag `r88-settings-voice-clarity`, push, and rebuild desktop `.app`:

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
