# R87 Settings & External Model Studio Redesign — Zero-Ambiguity Implementation Blueprint

- **Round**: R87 (`r87-settings-provider-studio`)
- **App Version Target**: `0.45.0` build `45` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Visual Temperament**: Calm Native macOS Studio (`System Settings × Raycast × Things 3` + `frontend-craft` precision: 3-tab top navigation `Models | Voice | General`, zero marathon scrolling, master-detail left provider list with subtle tint selection instead of loud full-bleed accent blocks, concentric border radii `12pt` outer / `8pt` inner, `tabular-nums` on latency/counts/cache sizes, fixed-size loading spinners with zero layout shift, `0.97` tactile press feedback with Reduce Motion parity, crisp Light & Dark appearance).
- **Goal**:
  1. **Fix All DeepSeek & Third-Party Connection Root Causes**:
     - Update DeepSeek default model from deprecated `"deepseek-v4-flash"` to `"deepseek-flash"` (with 1-click recommended chips `deepseek-flash`, `deepseek-v4-pro`, `deepseek-chat`), and auto-heal untouched legacy `"deepseek-v4-flash"` entries in `AIProviderSettingsStore` / `AIProviderPresetMemory` on load.
     - Replace the slow 40-line 5-field JSON connection check with a fast, 15s-timeout lightweight handshake (`AIClient.testConnection(apiKey:) -> AIConnectionPingResult`) measuring round-trip latency (`Connected · 380 ms`) and tolerating reasoning models (`reasoning_content`).
     - Eliminate mid-typing string mutation: NEVER call `.normalized` on every keystroke in `Base URL` or `Model` (fixing space-eating and OpenAI empty-field bounce-back); normalize strictly on commit (`Test & Activate`, `Save`, `Fetch`).
     - Provide a 1-click `Reset Default` action whenever a preset's edited `Base URL`, `endpointKind`, or `model` diverges from its factory preset default.
  2. **Future-Proof Declarative Provider Registry, Dual-Region Endpoints & Native Anthropic Protocol**:
     - Expand `AIProviderPreset` into an 11-entry declarative registry preserving all existing preset IDs (`openai`, `deepseek`, `gemini`, `anthropic`, `kimi-moonshot`, `qwen-dashscope`, `glm-zhipu`, `minimax`, `openrouter`, `siliconflow`, `openai-compatible-custom`).
     - Add first-class `China / Global` 1-click region endpoint switching on dual-region providers (`Kimi`, `Qwen`, `GLM`, `MiniMax`, `SiliconFlow`), defaulting to `China` while matching BOTH regional URLs in `AIProviderPreset.matchingPreset(for:)`.
     - Add native Anthropic Messages support (`AIEndpointKind.anthropicMessages`, `/v1/messages` with `x-api-key` and `anthropic-version: 2023-06-01`) alongside `.responses` and `.chatCompletions`.
     - Extend `SpeechAPIKeyStore` so `.gemini` speech automatically reuses `api-key.gemini` when no dedicated speech key is set (symmetric with `.openAI` reusing `api-key.openai`).
  3. **3-in-1 Model Selection (`Recommended Chips + Live /models Fetch + Free Input`)**:
     - Expose curated recommended model pills directly beneath the `Model` input field (no hidden disclosure needed).
     - Add `AIModelDiscoveryClient` (`GET <base>/models` supporting Bearer auth and Anthropic `x-api-key` headers, stripping Gemini `"models/"` prefix, filtering out non-chat audio/embedding/image models) wired to an inline `Fetch` searchable picker popover, degrading gracefully if a custom proxy does not implement `/models`.
  4. **3-Tab Native Settings Architecture & Honest Plain-Chinese Error Diagnostics**:
     - Restructure `SettingsSheet` (`680 × 520` min size) into 3 top tabs (`Models`, `Voice`, `General`) with a clean `Done` action (removing the conflicted global `Cancel / Save` toolbar).
     - Safe inspector isolation: clicking any provider in the left sidebar previews/edits that preset on the right **without** breaking or switching the currently active provider until the user clicks `Test & Activate`, `Use Provider` (when key already exists), or `Save & Use`. If `Test & Activate` fails while another provider is active, keep the previously working active provider intact!
     - Upgrade `AIProviderDiagnostics` to output clear **plain-Chinese troubleshooting guidance** (`402 余额不足`, `401 Key 无效或国内外节点选反`, `404/400 模型不存在`, `请求格式不匹配`, `429/5xx 限流拥堵`, `网络/域名不可达`) plus a secret-redacted `rawDetail` (`sk-...`, `AIza...`, `xai-...`, `Bearer ...` masked) rendered cleanly in both `SettingsSheet` and `ExplanationPanel`.
- **Out of Scope (Do NOT implement in R87)**:
  - Streaming SSE responses, Flashcard review mode, or persistent PDF inline annotations.
  - Changing `ReadingDocument`'s 8-field `Library.json` schema, `KeychainStore` service (`"NativeSpeakerReader"`), `BUNDLE_ID`, or `Application Support` directory name.
  - Exposing or echoing saved Keychain API key characters anywhere in UI text, logs, or screenshots (show `Saved in Keychain` badge only; show/hide eye toggle applies strictly to unsaved newly pasted draft text and clears immediately on save).
  - Adding any third-party SwiftPM dependencies.

---

## 1. Exact File Change List

### New Files (`NativeSpeakerCore`)
1. `Sources/NativeSpeakerCore/AIModelDiscoveryClient.swift` — Lightweight `GET /models` client (`AIModelDiscoveryClientProtocol` + `AIModelDiscoveryClient`) supporting OpenAI-compatible Bearer endpoints and Anthropic `/v1/models`, filtering obvious non-chat models, normalizing Gemini `"models/"` IDs, and redacting secrets on failure.

### Modified Code Files
2. `Sources/NativeSpeakerCore/AIClient.swift` — Add `AIEndpointKind.anthropicMessages` (`"Anthropic Messages"`, path `"messages"`), `AIConnectionPingResult` (`latencyMilliseconds: Int`, `model: String`), `func testConnection(apiKey: String) async throws -> AIConnectionPingResult` on `AIClient` / `OpenAIResponsesClient` / `PreviewAIClient`, Anthropic `/v1/messages` request/response encoding & parsing (`explain`, `askFollowUp`, `testConnection`), `reasoning_content` tolerance on `OpenAIChatMessage`, 15s timeout on `testConnection`, and broad secret redaction (`sk-`, `AIza`, `xai-`, `Bearer `).
3. `Sources/NativeSpeakerCore/AIProviderPreset.swift` — Upgrade to 11-entry declarative registry (`AIProviderCategory`, `AIProviderRegionEndpoint`, `AIRecommendedModel`), add `gemini`, `anthropic`, `qwen`, `openRouter`, `siliconFlow`, add `China / Global` region endpoints, recommended model pills, `apiKeyConsoleURL(forBaseURL:)`, multi-region `matchingPreset(for:)`, `resetConfiguration(for:)` on `AIProviderPresetMemory`, and legacy `"deepseek-v4-flash"` → `"deepseek-flash"` healing.
4. `Sources/NativeSpeakerCore/AIProviderSettingsStore.swift` — Auto-heal untouched legacy `"deepseek-v4-flash"` in loaded configuration and preset memory while keeping JSON schema 100% backwards-compatible.
5. `Sources/NativeSpeakerCore/AIProviderDiagnostic.swift` — Add `rawDetail: String?` on `AIProviderDiagnostic`, add secret redaction helper, classify HTTP `402` (balance/quota), region-aware `401/403`, HTTP `400/404` model-not-found, protocol-safe `400/422` (never suggesting `Responses` to non-Responses presets), `429/5xx`, and `URLError`, outputting concise plain-Chinese `title`, `summary`, and `suggestions`.
6. `Sources/NativeSpeakerCore/SpeechAPIKeyStore.swift` — Extend `effectiveKey(for:providerKeyStore:)` (renaming tuple flag or adding `usesSharedProviderKey: Bool` while keeping `usesSharedOpenAIKey` computed compatibility if needed, or updating call sites cleanly) so `.gemini` speech also reuses `ProviderAPIKeyStore` `api-key.gemini` when no dedicated `.gemini` speech key is saved.
7. `Sources/NativeSpeakerApp/AIServiceStatus.swift` — Extend `AIConnectionCheckStatus.passed(Date, latencyMilliseconds: Int? = nil)` so Settings displays round-trip latency (`Connected · 380 ms`).
8. `Sources/NativeSpeakerApp/DiagnosticSuggestionList.swift` — Render Chinese suggestions cleanly plus optional collapsible/selectable monospace `rawDetail` footer with 1-click Copy button.
9. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Implement safe Settings inspector state (`savedPresetIDsWithKeys: Set<String>`, `discoveredModelsByPresetID: [String: [String]]`, `isFetchingModels: Bool`, `modelDiscoveryMessage: String?`, `isUsingSharedProviderSpeechKey: Bool`), remove keystroke-time `.normalized` trimming, add `selectSettingsProviderPreset(_:)`, `selectProviderRegion(_:)`, `resetSelectedPresetToDefault()`, `fetchAvailableModels()`, `testAndActivateSelectedProvider()`, `saveSelectedProviderOnly()`, `activateSavedProvider(_:)`, update `verifyAIConnection()` alias, and bump fallback version to `"0.45.0"` / `"45"`.
10. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Complete redesign into 3-tab macOS Settings Studio (`Models` master-detail split, `Voice` harmonized layout with OpenAI & Gemini shared-key status, `General` updates + privacy) with `Done` dismissal, draft-only eye reveal toggle, `Get Key ↗` console links, `China | Global` region capsule, `Fetch` searchable model popover, recommended model chips, `Reset Default`, and inline Chinese diagnostics.
11. `Sources/NativeSpeakerApp/ExplanationPanel.swift` — Show `Open Settings` action button inside `inlineFailureBanner` whenever `failure.kind` is `.missingAPIKey`, `.requestFailed`, `.parseFailed`, or `.system` (not only when `.missingKey` mode).
12. `Scripts/package-macos-app.sh` — Bump `VERSION="0.45.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-45}"`.
13. `Sources/NativeSpeakerCoreChecks/main.swift` — Update existing preset/diagnostic checks to match R87 contracts and add 7 new deterministic TDD checks covering all R87 capabilities.

### Modified Documentation Files (Lightweight Cadence)
14. `STATE.md` — Update snapshot to R87 (`0.45.0` build `45`, tag `r87-settings-provider-studio`).
15. `Docs/maintenance-log.md` — Prepend concise R87 log entry.
16. `Docs/manual-app-smoke-test.md` — Update Settings / Provider smoke steps for the 3-tab master-detail studio.
17. `README.md` — Update AI Provider Settings documentation and version `0.45.0` build `45`.

---

## 2. Interface Contracts & Exact Behavior

### Component 1: Protocol Adapter, Anthropic Messages & Fast Connection Ping (`AIClient.swift`)

#### `AIEndpointKind`
```swift
public enum AIEndpointKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case chatCompletions
    case responses
    case anthropicMessages

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .chatCompletions:
            "Chat Completions"
        case .responses:
            "OpenAI Responses"
        case .anthropicMessages:
            "Anthropic Messages"
        }
    }

    fileprivate var pathComponent: String {
        switch self {
        case .chatCompletions:
            "chat/completions"
        case .responses:
            "responses"
        case .anthropicMessages:
            "messages"
        }
    }
}
```
- **Endpoint URL rule (`AIProviderConfiguration.endpointURL()`)**:
  - For `.anthropicMessages`: if normalized `baseURL` (trimmed of trailing `/`) ends with `/messages`, keep it; if it ends with `/v1`, append `/messages` (`https://api.anthropic.com/v1/messages`); if it is bare `https://api.anthropic.com` (no `/v1` and path is empty), append `/v1/messages` so both `https://api.anthropic.com` and `https://api.anthropic.com/v1` work seamlessly!
  - For `.chatCompletions` and `.responses`: keep existing suffix check (`base.hasSuffix(endpointPath) ? base : "\(base)/\(endpointPath)"`).
- **Headers & Payloads in `OpenAIResponsesClient`**:
  - When `configuration.endpointKind == .anthropicMessages`:
    - Headers:
      - `x-api-key: <apiKey>` (do NOT send `Authorization: Bearer`)
      - `anthropic-version: 2023-06-01`
      - `Content-Type: application/json`
    - Request body:
      ```swift
      struct AnthropicMessagesRequest: Encodable {
          let model: String
          let max_tokens: Int
          let messages: [OpenAIChatMessage] // role: "user", content: prompt
      }
      ```
      Use `max_tokens: 1536` for `explain` and `askFollowUp`, and `max_tokens: 128` for `testConnection`.
    - Response decoding:
      ```swift
      struct AnthropicMessagesResponse: Decodable {
          struct ContentBlock: Decodable {
              let type: String?
              let text: String?
          }
          let content: [ContentBlock]
      }
      ```
      Join non-empty `content.compactMap(\.text)` with `"\n"` and trim; for `explain`, feed into `ExplanationResultParser.parseGeneratedText(text)`.
- **Fast Lightweight Connection Test**:
  ```swift
  public struct AIConnectionPingResult: Equatable, Sendable {
      public var latencyMilliseconds: Int
      public var model: String

      public init(latencyMilliseconds: Int, model: String) {
          self.latencyMilliseconds = latencyMilliseconds
          self.model = model
      }
  }
  ```
  - Add `func testConnection(apiKey: String) async throws -> AIConnectionPingResult` to `AIClient`.
  - In `OpenAIResponsesClient.testConnection(apiKey:)`:
    - Validate non-empty trimmed `apiKey` (throw `.missingAPIKey` if empty) and `try endpointOverride ?? configuration.endpointURL()`.
    - Build `POST` request with `urlRequest.timeoutInterval = 15` and prompt `"Reply with OK."`.
    - Measure elapsed wall time around `session.data(for: urlRequest)` (`max(1, Int(elapsedMilliseconds))`).
    - Check HTTP `200..<300` (otherwise throw `AIClientError.requestFailed(httpResponse.statusCode, Self.safeErrorMessage(from: data))`).
    - Verify readable payload according to `endpointKind`:
      - `.responses`: `ExplanationResultParser.parsePlainTextFromResponsesData(data)` non-empty.
      - `.chatCompletions`: decode `OpenAIChatCompletionsResponse` where `OpenAIChatMessage` decodes BOTH `content: String?` and `reasoningContent: String?` (`CodingKeys`: `role`, `content`, `reasoningContent = "reasoning_content"`). Succeed if `choices.first` exists and either `content` or `reasoningContent` is non-empty!
      - `.anthropicMessages`: decode `AnthropicMessagesResponse` with non-empty `content`.
    - Return `AIConnectionPingResult(latencyMilliseconds: ms, model: configuration.model)`.
- **Shared Secret Redaction (`AISecretRedactor`)**:
  - Expose `public enum AISecretRedactor { public static func redact(_ message: String) -> String }` in `AIClient.swift` so `AIClient`, `AIProviderDiagnostics`, and `AIModelDiscoveryClient` all share one sanitizer masking:
    - `sk-[A-Za-z0-9_\-\*]{4,}` → `"[redacted key]"`
    - `AIza[A-Za-z0-9_\-]{6,}` → `"[redacted key]"`
    - `xai-[A-Za-z0-9_\-]{4,}` → `"[redacted key]"`
    - `(?i)Bearer\s+[A-Za-z0-9\._\-]{6,}` → `"Bearer [redacted]"`

---

### Component 2: Declarative Provider Registry & Dual-Region Support (`AIProviderPreset.swift` & `AIProviderSettingsStore.swift`)

```swift
public enum AIProviderCategory: String, CaseIterable, Sendable {
    case direct = "Providers"
    case routers = "Routers"
    case custom = "Custom"
}

public struct AIProviderRegionEndpoint: Identifiable, Equatable, Sendable {
    public let id: String          // "cn" or "global"
    public let title: String       // "China" or "Global"
    public let baseURL: String
    public let consoleURLString: String?

    public init(id: String, title: String, baseURL: String, consoleURLString: String? = nil) {
        self.id = id
        self.title = title
        self.baseURL = baseURL
        self.consoleURLString = consoleURLString
    }
}

public struct AIRecommendedModel: Identifiable, Equatable, Sendable {
    public let id: String          // exact model slug, e.g. "deepseek-flash"
    public let label: String?      // optional short tag, e.g. "Fast", "Pro", "Compat"

    public init(_ id: String, label: String? = nil) {
        self.id = id
        self.label = label
    }
}
```

Extend `AIProviderPreset` (keeping existing initializer/properties backwards-compatible where practical):
- Properties:
  - `id: String`
  - `title: String`
  - `subtitle: String`
  - `setupHint: String`
  - `category: AIProviderCategory`
  - `iconSystemName: String`
  - `configuration: AIProviderConfiguration`
  - `regions: [AIProviderRegionEndpoint]`
  - `recommendedModels: [AIRecommendedModel]`
  - `defaultConsoleURLString: String?`
  - `additionalMatchingBaseURLs: [String]` (e.g. `["https://api.deepseek.com/v1", "https://api.anthropic.com"]`)
  - `requiresManualConnectionDetails: Bool`
- Helpers on `AIProviderPreset`:
  - `public func activeRegion(for baseURL: String) -> AIProviderRegionEndpoint?` (compares normalized `baseURL` against `regions`)
  - `public func consoleURL(for baseURL: String) -> URL?` (returns matching region's `consoleURLString` if present, else `defaultConsoleURLString`)
  - `public func isModified(from draft: AIProviderConfiguration) -> Bool` (returns `false` for `.custom`; for presets, returns `true` if `draft.normalized` differs from `configuration.normalized` unless the ONLY difference is selecting one of `regions`'s official `baseURL`s or one of `recommendedModels`? **Important**: `Reset Default` in the `Advanced` footer should be enabled whenever `draft.normalized.endpointKind != configuration.endpointKind` OR `!allOfficialBaseURLs.contains(normalizedBaseURL(draft.baseURL))` OR `draft.normalized.model != configuration.model`, so the user can ALWAYS click `Reset Default` to restore clean factory settings!).

#### Exact 11 Registry Presets (`AIProviderPreset.all` order)
1. **`openAI`** (`id: "openai"`, category: `.direct`, icon: `"sparkles"`):
   - `configuration`: `.defaultOpenAI` (`providerKind: .openAI`, `endpointKind: .responses`, `baseURL: "https://api.openai.com/v1"`, `model: "gpt-4.1-mini"`)
   - `recommendedModels`: `[.init("gpt-4.1-mini", label: "Default"), .init("gpt-6-luna", label: "Fast"), .init("gpt-6.2-sol", label: "Quality")]`
   - `defaultConsoleURLString`: `"https://platform.openai.com/api-keys"`
2. **`deepSeek`** (`id: "deepseek"`, category: `.direct`, icon: `"bolt.horizontal.circle"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://api.deepseek.com"`, `model: "deepseek-flash"`
   - `additionalMatchingBaseURLs`: `["https://api.deepseek.com/v1"]`
   - `recommendedModels`: `[.init("deepseek-flash", label: "Fast"), .init("deepseek-v4-pro", label: "Pro"), .init("deepseek-chat", label: "Compat")]`
   - `defaultConsoleURLString`: `"https://platform.deepseek.com/api_keys"`
3. **`gemini`** (`id: "gemini"`, category: `.direct`, icon: `"wand.and.stars"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://generativelanguage.googleapis.com/v1beta/openai"`, `model: "gemini-2.5-flash"`
   - `recommendedModels`: `[.init("gemini-2.5-flash", label: "Fast"), .init("gemini-3.8-flash", label: "New"), .init("gemini-2.5-pro", label: "Pro")]`
   - `defaultConsoleURLString`: `"https://aistudio.google.com/apikey"`
4. **`anthropic`** (`id: "anthropic"`, category: `.direct`, icon: `"text.quote"`):
   - `configuration`: `.openAICompatible`, `.anthropicMessages`, `baseURL: "https://api.anthropic.com/v1"`, `model: "claude-haiku-5-5"`
   - `additionalMatchingBaseURLs`: `["https://api.anthropic.com"]`
   - `recommendedModels`: `[.init("claude-haiku-5-5", label: "Fast"), .init("claude-sonnet-5-5", label: "Balanced"), .init("claude-sonnet-4-5", label: "Compat")]`
   - `defaultConsoleURLString`: `"https://console.anthropic.com/settings/keys"`
5. **`kimi`** (`id: "kimi-moonshot"`, title: `"Kimi / Moonshot"`, category: `.direct`, icon: `"moon.stars"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://api.moonshot.cn/v1"`, `model: "kimi-k3.1-pro-highspeed"`
   - `regions`:
     - `.init(id: "cn", title: "China", baseURL: "https://api.moonshot.cn/v1", consoleURLString: "https://platform.moonshot.cn/console/api-keys")`
     - `.init(id: "global", title: "Global", baseURL: "https://api.moonshot.ai/v1", consoleURLString: "https://platform.moonshot.ai/console/api-keys")`
   - `recommendedModels`: `[.init("kimi-k3.1-pro-highspeed", label: "Fast"), .init("kimi-k3.1-pro", label: "Pro"), .init("kimi-k2.6", label: "Compat")]`
6. **`qwen`** (`id: "qwen-dashscope"`, title: `"Qwen / Bailian"`, category: `.direct`, icon: `"cloud"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1"`, `model: "qwen-plus"`
   - `regions`:
     - `.init(id: "cn", title: "China", baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1", consoleURLString: "https://bailian.console.aliyun.com/?apiKey=1")`
     - `.init(id: "global", title: "Global", baseURL: "https://dashscope-intl.aliyuncs.com/compatible-mode/v1", consoleURLString: "https://modelstudio.console.alibabacloud.com/")`
   - `recommendedModels`: `[.init("qwen-plus", label: "Balanced"), .init("qwen-turbo", label: "Fast"), .init("qwen-max", label: "Max")]`
7. **`glmZhipu`** (`id: "glm-zhipu"`, title: `"GLM / Zhipu"`, category: `.direct`, icon: `"cpu"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://open.bigmodel.cn/api/paas/v4"`, `model: "glm-5.3-flash"`
   - `regions`:
     - `.init(id: "cn", title: "China", baseURL: "https://open.bigmodel.cn/api/paas/v4", consoleURLString: "https://open.bigmodel.cn/usercenter/apikeys")`
     - `.init(id: "global", title: "Global", baseURL: "https://api.z.ai/api/paas/v4", consoleURLString: "https://z.ai/manage-apikey/apikey-list")`
   - `recommendedModels`: `[.init("glm-5.3-flash", label: "Fast"), .init("glm-5.3", label: "Pro"), .init("glm-5.1", label: "Compat")]`
8. **`minimax`** (`id: "minimax"`, title: `"MiniMax"`, category: `.direct`, icon: `"waveform"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://api.minimaxi.com/v1"`, `model: "MiniMax-M4-Highspeed"`
   - `regions`:
     - `.init(id: "cn", title: "China", baseURL: "https://api.minimaxi.com/v1", consoleURLString: "https://platform.minimaxi.com/user-center/basic-information/interface-key")`
     - `.init(id: "global", title: "Global", baseURL: "https://api.minimax.io/v1", consoleURLString: "https://platform.minimax.io/user-center/basic-information/interface-key")`
   - `recommendedModels`: `[.init("MiniMax-M4-Highspeed", label: "Fast"), .init("MiniMax-M4", label: "Pro"), .init("MiniMax-M3", label: "Compat")]`
9. **`openRouter`** (`id: "openrouter"`, title: `"OpenRouter"`, category: `.routers`, icon: `"arrow.triangle.branch"`):
   - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://openrouter.ai/api/v1"`, `model: "deepseek/deepseek-chat"`
   - `recommendedModels`: `[.init("deepseek/deepseek-chat", label: "Value"), .init("google/gemini-2.5-flash", label: "Fast"), .init("anthropic/claude-sonnet-4.5", label: "Quality")]`
   - `defaultConsoleURLString`: `"https://openrouter.ai/settings/keys"`
10. **`siliconFlow`** (`id: "siliconflow"`, title: `"SiliconFlow"`, category: `.routers`, icon: `"point.3.connected.trianglepath.dotted"`):
    - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: "https://api.siliconflow.cn/v1"`, `model: "deepseek-ai/DeepSeek-V3"`
    - `regions`:
      - `.init(id: "cn", title: "China", baseURL: "https://api.siliconflow.cn/v1", consoleURLString: "https://cloud.siliconflow.cn/account/ak")`
      - `.init(id: "global", title: "Global", baseURL: "https://api.siliconflow.com/v1", consoleURLString: "https://cloud.siliconflow.com/account/ak")`
    - `recommendedModels`: `[.init("deepseek-ai/DeepSeek-V3", label: "Popular"), .init("Qwen/Qwen3-32B", label: "Fast")]`
11. **`custom`** (`id: "openai-compatible-custom"`, title: `"Custom"`, category: `.custom`, icon: `"slider.horizontal.3"`):
    - `configuration`: `.openAICompatible`, `.chatCompletions`, `baseURL: ""`, `model: ""`
    - `requiresManualConnectionDetails: true`

- **Legacy DeepSeek Auto-Healing**:
  - Add `public static func healLegacyConfiguration(_ configuration: AIProviderConfiguration) -> AIProviderConfiguration`:
    If `matchingPreset(for: configuration).id == AIProviderPreset.deepSeek.id` and `configuration.model.trimmingCharacters(in: .whitespacesAndNewlines) == "deepseek-v4-flash"`, replace `model` with `"deepseek-flash"`. Apply this in `AIProviderSettingsStore.load()` and `loadPresetMemory()`!
- **`AIProviderPresetMemory.reset(presetID:)`**:
  - `public mutating func reset(for presetID: String)` removes `configurationsByPresetID[presetID]` so `configuration(for: preset)` returns the clean factory default `preset.configuration.normalized`.

---

### Component 3: Live `/models` Discovery (`AIModelDiscoveryClient.swift`)

```swift
public protocol AIModelDiscoveryClientProtocol: Sendable {
    func fetchModels(configuration: AIProviderConfiguration, apiKey: String) async throws -> [String]
}

public struct AIModelDiscoveryClient: AIModelDiscoveryClientProtocol {
    private let session: URLSession
    private let timeoutInterval: TimeInterval

    public init(session: URLSession = .shared, timeoutInterval: TimeInterval = 12)

    public static func modelsEndpointURL(for configuration: AIProviderConfiguration) throws -> URL
    public func fetchModels(configuration: AIProviderConfiguration, apiKey: String) async throws -> [String]
}
```
- **`modelsEndpointURL(for:)`**:
  - Validates non-empty `baseURL` with `http` or `https` scheme and valid `host`.
  - Strips trailing `/`, strips trailing `/chat/completions`, `/responses`, or `/messages` if present.
  - For `.anthropicMessages`, if the stripped base is bare `https://api.anthropic.com` (empty path), appends `/v1/models`; otherwise appends `/models` unless already ending in `/models`.
- **`fetchModels(configuration:apiKey:)`**:
  - Requires non-empty trimmed `apiKey` (else throws `AIClientError.missingAPIKey`).
  - Sends `GET` with `timeoutInterval = 12`:
    - If `configuration.endpointKind == .anthropicMessages`: sets `x-api-key: <apiKey>` and `anthropic-version: 2023-06-01`.
    - Otherwise: sets `Authorization: Bearer <apiKey>`.
  - Non-2xx status → throws `AIClientError.requestFailed(statusCode, safeRedactedMessage)`.
  - Decodes `{"data": [{"id": "..."}]}` (and fallback `{"models": [{"name": "..."}]}` if encountered):
    - Strips leading `"models/"` prefix if `url.host?.contains("googleapis.com") == true`.
    - Filters out obvious non-chat models (case-insensitive substrings: `"embedding"`, `"whisper"`, `"tts"`, `"dall-e"`, `"moderation"`, `"babbage-002"`, `"davinci-002"`, `"audio-preview"`, `"realtime"`).
    - Deduplicates while preserving useful order (putting recommended models first if present, then sorted/provider order).
    - Throws `AIClientError.invalidResponse` only if payload isn't valid JSON; returns `[String]` (if empty after filtering, returns raw non-empty IDs).

---

### Component 4: Plain-Chinese Error Diagnostics with Sanitized Raw Detail (`AIProviderDiagnostic.swift` & `DiagnosticSuggestionList.swift`)

```swift
public struct AIProviderDiagnostic: Equatable, Sendable {
    public var title: String
    public var summary: String
    public var suggestions: [String]
    public var rawDetail: String?

    public init(title: String, summary: String, suggestions: [String], rawDetail: String? = nil)
}
```
- **Exact Classification Order in `AIProviderDiagnostics.diagnose(_:configuration:)`**:
  - Always sanitize any server/error string through `AISecretRedactor.redact(...)` before storing in `rawDetail` (trim to 400 chars; set `nil` if empty).
  1. **`.missingAPIKey`**:
     - `title`: `"缺少 API Key"`
     - `summary`: `"需要先填写 \(providerName) 的 API Key 才能启用实时精讲。"`
     - `suggestions`: `["在 API Key 输入框粘贴 \(providerName) 的密钥。", "点击「Test & Activate」验证并一键启用。"]`
  2. **`.invalidConfiguration(let message)`**:
     - `title`: `"连接参数未填完整"`
     - `summary`: Chinese summary explaining whether `Base URL` or `Model` is missing/invalid (`rawDetail: message`).
  3. **`.requestFailed(let statusCode, let message)`**:
     - **Case A — Balance / Quota (`statusCode == 402` or `normalizedMessage` contains `"insufficient balance"`, `"insufficient_quota"`, `"balance"`, `"arrears"`, `"billing"`, `"credit balance is too low"`)**:
       - `title`: `"账户余额或 API 额度不足 (\(statusCode))"`
       - `summary`: `"\(providerName) 返回额度不足（注意：网页端会员与 API 账户余额通常分开计费）。"`
       - `suggestions`: `["前往 \(providerName) 开放平台控制台确认 API 账户余额或免费额度。", "充值或开启额度后，回到此处点击「Test & Activate」重试。"]`
     - **Case B — Auth / Region mismatch (`statusCode == 401 || statusCode == 403` or `normalizedMessage` contains `"invalid api key"`, `"incorrect api key"`, `"authentication"`, `"unauthorized"`, `"forbidden"`, `"permission"`, `"api_key"`)**:
       - `title`: `"API Key 无效或无访问权限 (\(statusCode))"`
       - `summary`: `"\(providerName) 拒绝了当前密钥或账号权限。"`
       - `suggestions`:
         - **If `preset.regions.count > 1`**: first suggestion MUST be `"该平台区分「China（国内站）」与「Global（海外站）」，两边密钥互不通用，请尝试点击右上角切换节点后再测。"`
         - Plus `"检查粘贴的 API Key 是否完整、未混入其他平台的密钥。"`, `"确认该账号已开通模型「\(configuration.model)」的调用权限。"`
     - **Case C — Model or Endpoint Not Found (`statusCode == 404` or `normalizedMessage` contains `"model not exist"`, `"does not exist"`, `"unknown model"`, `"model_not_found"`, `"not found"`, `"invalid model"`)**:
       - `title`: `"找不到该模型或接口路径 (\(statusCode))"`
       - `summary`: `"\(providerName) 找不到模型「\(configuration.model)」，或接口地址路径有误。"`
       - `suggestions`: `["点击模型框右侧的「Fetch」拉取账号可用模型，或直接点选下方推荐模型胶囊。", "若修改过高级连接参数，可在底部 Advanced 中点击「Reset Default」恢复官方默认地址。"]`
     - **Case D — Request Shape / Protocol Mismatch (`statusCode == 400 || statusCode == 422`)**:
       - `title`: `"请求参数或协议不匹配 (\(statusCode))"`
       - `summary`: `"服务商已收到请求，但拒绝了当前请求格式或模型参数。"`
       - `suggestions`:
         - If `configuration.endpointKind == .responses`: include `"大多数第三方兼容服务商不支持 OpenAI Responses，请在底部 Advanced 中将协议切换为「Chat Completions」。"`
         - Else: include `"检查当前模型名「\(configuration.model)」是否支持普通对话生成，或换用下方推荐模型胶囊重试。"`, `"查看下方服务商原始报错详情定位具体参数问题。"`
     - **Case E — Rate Limit / Server Busy (`statusCode == 408 || statusCode == 429 || statusCode >= 500`)**:
       - `title`: `"服务商限流或暂时繁忙 (\(statusCode))"`
       - `summary`: `"请求过于频繁（429）或服务商节点暂时拥堵。"`
       - `suggestions`: `["稍等几秒后重试，或在阅读器中框选更短的句子。", "若持续发生，可在左侧切换另一个已配置的服务商。"]`
  4. **`.invalidResponse`**:
     - `title`: `"返回内容无法解析"`
     - `summary`: `"服务商已响应，但没有返回可读取的文本内容。"`
  5. **`URLError`** (offline/DNS, timeout, TLS): concise plain-Chinese titles (`"网络或接口地址无法连接"`, `"连接超时"`, `"安全证书校验失败"`) and suggestions.

---

### Component 5: Shared Speech Key Expansion (`SpeechAPIKeyStore.swift`)

- Extend `SpeechAPIKeyStore.effectiveKey(for:providerKeyStore:)`:
  - Return `(key: String, usesSharedProviderKey: Bool)?` (or keep `usesSharedOpenAIKey` as a backwards-compatible alias if any check reads it, or update `ReaderViewModel` + checks cleanly):
  - When no dedicated speech key exists for `engine`:
    - If `engine == .openAI`, check `providerKeyStore.readKey(forPresetID: AIProviderPreset.openAI.id)` → `(shared, true)`.
    - If `engine == .gemini`, check `providerKeyStore.readKey(forPresetID: AIProviderPreset.gemini.id)` → `(shared, true)`.
  - Deleting a dedicated speech key NEVER deletes `api-key.openai` or `api-key.gemini`.

---

### Component 6: 3-Tab Native Settings Studio (`SettingsSheet.swift` & `ReaderViewModel.swift`)

#### Window & Top Bar
- `SettingsSheet` size: `.frame(minWidth: 680, idealWidth: 700, minHeight: 520, idealHeight: 540)`.
- Top bar (`52pt` height, subtle bottom divider):
  - Centered segmented/pill tab switcher (`SettingsTab`: `.models` `"Models"`, `.voice` `"Voice"`, `.general` `"General"`).
  - Trailing `"Done"` button (`.keyboardShortcut(.cancelAction)` so `Esc` closes cleanly without rolling back saved work; stops any playing voice sample on disappear).

#### Tab 1: `Models` (Master-Detail Split)
- **Left Provider Sidebar (`196pt` width)**:
  - Scrollable clean vertical list grouped by `AIProviderCategory` (`Providers`, `Routers`, `Custom` separated by quiet uppercase `.caption2` headers / subtle divider).
  - Each `ProviderSidebarRow`:
    - Concentric `8pt` rounded row inside `8pt` padded column (`minHeight: 32pt`, comfortable hit area).
    - Leading `16pt` SF Symbol (`preset.iconSystemName`) + `preset.title` (`.callout`, `.medium` when selected).
    - Selection style: soft translucent surface (`Color.accentColor.opacity(0.13)`) + `1pt` subtle stroke (`Color.accentColor.opacity(0.32)`), primary text color (NEVER screaming full-bleed blue background with white text!).
    - Trailing status indicator:
      - If `viewModel.activeProviderPresetID == preset.id && viewModel.hasSavedActiveAPIKey`: `7×7` emerald dot (`Circle().fill(Color.green)`) with accessibility label `"Active"`.
      - Else if `viewModel.savedPresetIDsWithKeys.contains(preset.id)`: subtle `Image(systemName: "key.fill").font(.caption2).foregroundStyle(.secondary)` indicating ready for 1-click activation.
- **Right Provider Detail Workspace** (clean top-to-bottom flow inside a calm padded pane):
  1. **Header Strip**:
     - Left: `preset.title` (`.title3.weight(.semibold)`) + status badge pill:
       - `Active` (green tint capsule) when `selectedProviderPresetID == activeProviderPresetID && hasSavedActiveAPIKey`
       - `Active · Needs Key` (amber tint capsule) when `selectedProviderPresetID == activeProviderPresetID && !hasSavedActiveAPIKey`
       - `Key Saved` (neutral secondary capsule) when inactive but key exists in Keychain
     - Right:
       - If `!preset.regions.isEmpty`: compact `China | Global` segmented capsule updating `providerConfigurationDraft.baseURL` (and resetting transient connection status).
       - If `let url = preset.consoleURL(for: viewModel.providerConfigurationDraft.baseURL)`: `Link(destination: url)` styled as quiet `"Get Key ↗"` capsule button.
     - 1-line `preset.subtitle` (`.caption.foregroundStyle(.secondary)`).
  2. **Card 1 — API Key** (concentric `12pt` card, `14pt` padding, `8pt` inner field):
     - Header row: `"API Key"` + trailing saved indicator (`"Saved in Keychain"` in `.caption.foregroundStyle(.green)` + destructive borderless `"Remove"` button when `viewModel.hasSavedAPIKey`).
     - Input row: `SecureField` (or `TextField` when `showDraftKeyPlaintext == true` and `!viewModel.apiKeyDraft.isEmpty`) with `.labelsHidden()`, prompt `"Paste new key to replace saved key"` (if saved) or `"Paste \(preset.title) API key"`, plus trailing eye icon button (`eye` / `eye.slash`, enabled ONLY while `!viewModel.apiKeyDraft.isEmpty`, automatically reset to `false` whenever preset switches, key saves, or sheet closes!).
  3. **Card 2 — Model** (concentric `12pt` card, `14pt` padding):
     - Header row: `"Model"` + trailing `"Fetch"` button (`arrow.clockwise`, fixed-width spinner while `viewModel.isFetchingModels`, enabled when `viewModel.hasSavedAPIKey || !viewModel.apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty`).
     - Input row: editable `TextField` (`labelsHidden()`, prompt `"e.g. \(preset.configuration.model.isEmpty ? "model-name" : preset.configuration.model)"`, NO live `.normalized` mutation on keystroke!) + when fetched models exist for this preset, a clean menu/popover button (`"\(models.count) available ▾"` in `monospacedDigit()`) opening a searchable popover list to pick any returned model in 1 click!
     - If `!preset.recommendedModels.isEmpty`: horizontal flow of compact **Recommended Model Pills** (`PhraseCapsuleFlowLayout` or `HStack`), highlighting the active match with subtle teal/accent border and `0.97` tactile press feedback.
     - Quiet status line if `modelDiscoveryMessage` is non-nil (e.g. when a custom proxy doesn't support `/models`).
  4. **Collapsible `Advanced` Row** (auto-expanded when `preset.requiresManualConnectionDetails`, collapsed otherwise):
     - `Base URL` `TextField` (no live trim during typing; shows helper `"Appends /chat/completions, /responses, or /messages automatically."`).
     - `Protocol` `Picker` (`AIEndpointKind.allCases`: `Chat Completions`, `OpenAI Responses`, `Anthropic Messages`).
     - Trailing `"Reset Default"` button when `!preset.requiresManualConnectionDetails` and current draft differs from `preset.configuration`.
  5. **Inline Diagnostic / Connection Result Banner** (when `aiConnectionCheckStatus` is `.passed` or `.failed`, or `settingsErrorMessage != nil`):
     - `.passed(let date, let latencyMs)`: calm green strip `"Connected"` + latency in `monospacedDigit()` (`"· \(ms) ms"`) + timestamp.
     - `.failed(let failure)`: warm amber diagnostic card showing plain-Chinese `failure.title`, `failure.message`, `DiagnosticSuggestionList` (with Chinese repair steps + selectable/copyable redacted `Server detail`).
  6. **Sticky Bottom Action Bar** (separated by hairline divider, always visible without scrolling):
     - Left: quiet reassurance caption showing what Reader is currently using (`"Current active: \(viewModel.aiPathSummary)"`).
     - Right action buttons:
       - Secondary button:
         - If `hasUnsavedChanges`: `"Save"` (saves key/config for this preset without running network ping).
         - Else if `viewModel.hasSavedAPIKey && viewModel.selectedProviderPresetID != viewModel.activeProviderPresetID`: `"Use Provider"` (instantly switches active provider to this already-configured preset in 0ms!).
       - Primary prominent button (`.buttonStyle(.borderedProminent)`, `.keyboardShortcut(.defaultAction)`):
         - **`"Test & Activate"`** (fixed width/spinner slot while `.checking`; saves draft key & config for this preset, runs fast 15s `testConnection`, and on pass activates this preset as the live Reader provider; if test fails while *another* preset was already active & working, preserves the previously active provider and displays the diagnostic banner + a quiet `"Activate Anyway"` link/button so offline/proxy users are never locked out!).

#### Tab 2: `Voice`
- Clean single-screen card layout preserving 100% of R86 Pronunciation features (`Voice Engine`, offline voice quality tip, `Style`, per-engine `SpeechAPIKeyBlock` updated so BOTH `.openAI` and `.gemini` show `"Using your saved \(engine.title) API key"` when reusing Tab 1's key, `Custom speech endpoint` disclosure, `Accent`, `Speed`, `Test Voice` sample `"Ohhhh, I didn't realize you meant that!"`, and `Audio Cache` with `monospacedDigit()` size + `Clear`).

#### Tab 3: `General`
- Two calm cards on one screen:
  - **Updates Card**: `Version` (`0.45.0 (build 45)`), `Install mode`, `Automatically check for updates` toggle, `Status`, and `Check for Updates...` button.
  - **Privacy Card**: concise 4-row local-first privacy summary (`Upload scope`, `Speech`, `Local processing`, `Update check`).

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Update existing `providerPresetsProvideSafeConnectionDefaults` & `providerDiagnosticsGiveActionableSuggestions` to match the R87 registry & Chinese diagnostics, and write these **7 new deterministic TDD checks FIRST** (using temp directories, `InMemoryKeychainStore`, isolated `UserDefaults`, and `StubURLProtocol` — ZERO real Keychain, live Application Support, or live network calls):

1. `providerRegistryCoversAllPresetsRegionsAndHealsLegacyDeepSeek`:
   - Verifies all 11 preset IDs, verifies `deepSeek.configuration.model == "deepseek-flash"`, verifies `matchingPreset(for:)` matches BOTH China and Global Base URLs for `Kimi` (`.cn` & `.ai`), `MiniMax` (`minimaxi.com` & `minimax.io`), `GLM` (`open.bigmodel.cn` & `api.z.ai`), `Qwen`, and `SiliconFlow`, plus `https://api.deepseek.com/v1` and `https://api.anthropic.com`.
   - Verifies `AIProviderSettingsStore` auto-heals legacy `"deepseek-v4-flash"` to `"deepseek-flash"` while preserving user-chosen custom models like `"deepseek-chat"` or `"deepseek-v4-pro"`, and verifies `AIProviderPresetMemory.reset(for:)` restores factory defaults.
2. `anthropicMessagesAdapterFormatsHeadersAndParsesExplainFollowUpAndPing`:
   - Uses `StubURLProtocol` to assert `POST https://api.anthropic.com/v1/messages` sends `x-api-key`, `anthropic-version: 2023-06-01`, and NO `Authorization` header; verifies `explain`, `askFollowUp`, and `testConnection` decode `content` blocks and measure positive `latencyMilliseconds`.
3. `lightweightConnectionPingSucceedsForResponsesChatAndReasoningModels`:
   - Uses `StubURLProtocol` to verify `testConnection(apiKey:)` sends lightweight `"Reply with OK."` (NOT the 40-line coaching template), succeeds when a reasoning model returns `content: ""` with non-empty `reasoning_content`, and redacts `sk-`, `AIza`, `xai-`, and `Bearer` secrets on HTTP failure.
4. `modelDiscoveryClientFetchesFiltersAndNormalizesModels`:
   - Uses `StubURLProtocol` to verify `GET /models` on OpenAI-compatible (filtering out `whisper-1`, `text-embedding-3-small`, `dall-e-3` while keeping chat models), Gemini (stripping `"models/"` prefix), and Anthropic (`x-api-key` header on `/v1/models`).
5. `chineseDiagnosticsClassify402Region401Model400AndExposeRedactedRawDetail`:
   - Verifies HTTP `402` (`"Insufficient Balance"`) produces `"账户余额或 API 额度不足 (402)"` and includes `"Insufficient Balance"` in `rawDetail`.
   - Verifies HTTP `401` on `Kimi` suggests switching `China` / `Global` region.
   - Verifies HTTP `400` `"Model Not Exist"` classifies as model-not-found (NOT suggesting `Responses`!) and redacts any embedded `sk-...` key from `rawDetail`.
6. `speechAPIKeyStoreSharesBothOpenAIAndGeminiProviderKeysSafely`:
   - Uses `InMemoryKeychainStore` to verify `.gemini` speech reuses `api-key.gemini` when no dedicated `.gemini` speech key exists, dedicated `.gemini` speech key overrides it, and deleting dedicated speech key preserves `api-key.gemini`.
7. `aiValidationAndLegacyConfigurationRemainBackwardsCompatible`:
   - Verifies legacy `AIProviderConfiguration.json` snapshots from R31–R86 load without data loss and `ProviderAPIKeyStore` per-preset isolation remains intact across all 11 preset IDs.

---

## 4. Two-Batch Execution Plan + Headless Visual Aesthetic Gate (Hydrogen High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately and report if any compile/test failure repeats twice):

### Batch 1 — Declarative Registry, Protocol Adapters, `/models` Discovery, Chinese Diagnostics & All TDD Checks
1. Write/update all TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` first.
2. Implement Core layer:
   - `AIClient.swift` (`anthropicMessages`, `testConnection`, `reasoning_content`, `AISecretRedactor`)
   - `AIProviderPreset.swift` (11 presets, dual-region endpoints, recommended models, console URLs, `reset(for:)`, legacy DeepSeek healing)
   - `AIProviderSettingsStore.swift` (auto-healing `"deepseek-v4-flash"` on load)
   - `AIProviderDiagnostic.swift` (plain-Chinese diagnostics + `rawDetail`)
   - `AIModelDiscoveryClient.swift` (`GET /models` discovery & filtering)
   - `SpeechAPIKeyStore.swift` (Gemini + OpenAI shared provider key reuse)
3. Run `swift build`, `swift run NativeSpeakerCoreChecks`, `swift run NativeSpeakerExplainQualityChecks`, `swift run NativeSpeakerSmokeTests` and confirm 100% green before moving to Batch 2.

### Batch 2 — 3-Tab Settings Studio UI, ViewModel Safe Inspector, Headless Visual Inspection, Packaging & Git Closure
1. Update `AIServiceStatus.swift`, `DiagnosticSuggestionList.swift`, `ReaderViewModel.swift`, `SettingsSheet.swift`, and `ExplanationPanel.swift`.
2. **Mandatory Headless Visual Aesthetic Gate**:
   - Render offscreen PNG snapshots of `SettingsSheet` (using isolated temp `FileStore` + `InMemoryKeychainStore`, **ZERO real Keychain or production Application Support reads!**) to `/tmp/nsr-r87-*.png` across **Light & Dark appearances** and **4 key states**:
     1. `Models` tab — `DeepSeek` selected showing recommended chips, `Get Key ↗`, and `Test & Activate`;
     2. `Models` tab — `Kimi` selected showing `China | Global` region capsule + a simulated `402` or `401` Chinese diagnostic banner with redacted `Server detail`;
     3. `Voice` tab — showing shared Gemini/OpenAI key reuse state;
     4. `General` tab — Updates & Privacy cards.
   - Visually inspect every rendered PNG with `read_file` to verify alignment, concentric radii, button grouping, breathing room, contrast, Chinese line-wrapping, and zero truncation/squishing, fixing any visual flaw before packaging, then `rm -f /tmp/nsr-r87-*.png`.
3. Bump `Scripts/package-macos-app.sh` to `0.45.0` build `45`, update `STATE.md`, `Docs/maintenance-log.md`, `Docs/manual-app-smoke-test.md`, `README.md` (confirm ZERO hardcoded user home directory paths in tracked docs!).
4. Run full verification, commit, tag `r87-settings-provider-studio`, push, and rebuild desktop `.app`:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
git diff --check
```

After committing & tagging `r87-settings-provider-studio` and pushing `main` + tags, rebuild and verify the desktop bundle so its timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```
