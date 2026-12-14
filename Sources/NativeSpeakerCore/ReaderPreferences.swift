import CoreGraphics
import Foundation

public enum ReaderFontFamily: String, CaseIterable, Identifiable, Codable, Sendable {
    case sans
    case serif

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .sans: "Sans"
        case .serif: "Serif"
        }
    }
}

public enum ReaderLineSpacing: String, CaseIterable, Identifiable, Codable, Sendable {
    case compact
    case comfortable
    case relaxed

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .compact: "Compact"
        case .comfortable: "Balanced"
        case .relaxed: "Relaxed"
        }
    }
    public var points: Double {
        switch self {
        case .compact: 4
        case .comfortable: 7
        case .relaxed: 11
        }
    }
}

public enum ReaderContentWidth: String, CaseIterable, Identifiable, Codable, Sendable {
    case comfortable
    case wide
    case full

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .comfortable: "Focused"
        case .wide: "Wide"
        case .full: "Full"
        }
    }
    public var maxLineWidth: Double? {
        switch self {
        case .comfortable: 680
        case .wide: 860
        case .full: nil
        }
    }
}

public enum ReaderPaperTone: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case warmPaper
    case crisp

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .system: "System"
        case .warmPaper: "Warm Paper"
        case .crisp: "Crisp"
        }
    }
}

public enum SpeechAccent: String, CaseIterable, Identifiable, Codable, Sendable {
    case us
    case uk

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .us: "US English"
        case .uk: "UK English"
        }
    }
    public var languageCode: String {
        switch self {
        case .us: "en-US"
        case .uk: "en-GB"
        }
    }
}

public enum SpeechRatePreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case slow
    case normal
    case brisk

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .slow: "0.85×"
        case .normal: "1.0×"
        case .brisk: "1.15×"
        }
    }
    public var avSpeechRate: Float {
        switch self {
        case .slow: 0.42
        case .normal: 0.50
        case .brisk: 0.56
        }
    }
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
}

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

public struct ReaderPreferences: Codable, Equatable, Sendable {
    public static let minFontSize: Double = 14
    public static let maxFontSize: Double = 22

    public var fontFamily: ReaderFontFamily
    public var fontSize: Double
    public var lineSpacing: ReaderLineSpacing
    public var contentWidth: ReaderContentWidth
    public var paperTone: ReaderPaperTone
    public var speechAccent: SpeechAccent
    public var speechRate: SpeechRatePreset
    public var speechEngine: SpeechEngineKind
    public var speechStyle: SpeechStylePreset
    public var speechCustomConfiguration: SpeechCustomConfiguration

    public init(
        fontFamily: ReaderFontFamily = .sans,
        fontSize: Double = 16,
        lineSpacing: ReaderLineSpacing = .comfortable,
        contentWidth: ReaderContentWidth = .comfortable,
        paperTone: ReaderPaperTone = .system,
        speechAccent: SpeechAccent = .us,
        speechRate: SpeechRatePreset = .normal,
        speechEngine: SpeechEngineKind = .systemOffline,
        speechStyle: SpeechStylePreset = .conversational,
        speechCustomConfiguration: SpeechCustomConfiguration = .default
    ) {
        self.fontFamily = fontFamily
        self.fontSize = Self.clampFontSize(fontSize)
        self.lineSpacing = lineSpacing
        self.contentWidth = contentWidth
        self.paperTone = paperTone
        self.speechAccent = speechAccent
        self.speechRate = speechRate
        self.speechEngine = speechEngine
        self.speechStyle = speechStyle
        self.speechCustomConfiguration = speechCustomConfiguration.normalized
    }

    private enum CodingKeys: String, CodingKey {
        case fontFamily
        case fontSize
        case lineSpacing
        case contentWidth
        case paperTone
        case speechAccent
        case speechRate
        case speechEngine
        case speechStyle
        case speechCustomConfiguration
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = Self.default
        self.fontFamily = try container.decodeIfPresent(ReaderFontFamily.self, forKey: .fontFamily) ?? defaults.fontFamily
        let decodedSize = try container.decodeIfPresent(Double.self, forKey: .fontSize) ?? defaults.fontSize
        self.fontSize = Self.clampFontSize(decodedSize)
        self.lineSpacing = try container.decodeIfPresent(ReaderLineSpacing.self, forKey: .lineSpacing) ?? defaults.lineSpacing
        self.contentWidth = try container.decodeIfPresent(ReaderContentWidth.self, forKey: .contentWidth) ?? defaults.contentWidth
        self.paperTone = try container.decodeIfPresent(ReaderPaperTone.self, forKey: .paperTone) ?? defaults.paperTone
        self.speechAccent = try container.decodeIfPresent(SpeechAccent.self, forKey: .speechAccent) ?? defaults.speechAccent
        self.speechRate = try container.decodeIfPresent(SpeechRatePreset.self, forKey: .speechRate) ?? defaults.speechRate
        self.speechEngine = try container.decodeIfPresent(SpeechEngineKind.self, forKey: .speechEngine) ?? defaults.speechEngine
        self.speechStyle = try container.decodeIfPresent(SpeechStylePreset.self, forKey: .speechStyle) ?? defaults.speechStyle
        self.speechCustomConfiguration = (try container.decodeIfPresent(SpeechCustomConfiguration.self, forKey: .speechCustomConfiguration) ?? defaults.speechCustomConfiguration).normalized
    }

    public static let `default` = ReaderPreferences()

    public static func clampFontSize(_ value: Double) -> Double {
        min(max(value.rounded(), minFontSize), maxFontSize)
    }

    public var clampedFontSize: Double {
        Self.clampFontSize(fontSize)
    }

    public var normalized: ReaderPreferences {
        var copy = self
        copy.fontSize = Self.clampFontSize(copy.fontSize)
        return copy
    }

    public var persistedNormalized: ReaderPreferences {
        var copy = normalized
        copy.speechCustomConfiguration = copy.speechCustomConfiguration.normalized
        return copy
    }

    public var hasCustomTypography: Bool {
        let defaults = Self.default
        return fontFamily != defaults.fontFamily
            || clampedFontSize != defaults.clampedFontSize
            || lineSpacing != defaults.lineSpacing
            || contentWidth != defaults.contentWidth
            || paperTone != defaults.paperTone
    }

    public mutating func resetTypographyDefaults() {
        let defaults = Self.default
        fontFamily = defaults.fontFamily
        fontSize = defaults.fontSize
        lineSpacing = defaults.lineSpacing
        contentWidth = defaults.contentWidth
        paperTone = defaults.paperTone
    }
}

public struct FloatingSelectionPlacementResult: Equatable, Sendable {
    public var center: CGPoint
    public var placedAboveSelection: Bool
    public var usedFallback: Bool

    public init(center: CGPoint, placedAboveSelection: Bool, usedFallback: Bool) {
        self.center = center
        self.placedAboveSelection = placedAboveSelection
        self.usedFallback = usedFallback
    }
}

public enum FloatingSelectionPlacement {
    public static func calculate(
        selectionRect: CGRect?,
        containerSize: CGSize,
        pillSize: CGSize,
        margin: CGFloat = 12,
        verticalGap: CGFloat = 10,
        fallbackBottomInset: CGFloat = 20
    ) -> FloatingSelectionPlacementResult {
        let minX = margin + pillSize.width / 2
        let maxX = max(minX, containerSize.width - margin - pillSize.width / 2)
        let fallbackCenter = CGPoint(
            x: containerSize.width / 2,
            y: max(margin + pillSize.height / 2, containerSize.height - fallbackBottomInset - pillSize.height / 2)
        )

        let containerRect = CGRect(origin: .zero, size: containerSize)
        guard let rect = selectionRect,
              !rect.isNull,
              !rect.isEmpty,
              rect.intersects(containerRect) else {
            return FloatingSelectionPlacementResult(
                center: fallbackCenter,
                placedAboveSelection: false,
                usedFallback: true
            )
        }

        let clampedX: CGFloat
        if containerSize.width <= pillSize.width + margin * 2 {
            clampedX = containerSize.width / 2
        } else {
            clampedX = min(max(rect.midX, minX), maxX)
        }
        let minCenterY = margin + pillSize.height / 2
        let maxCenterY = containerSize.height - margin - pillSize.height / 2

        let aboveY = rect.minY - verticalGap - pillSize.height / 2
        if aboveY >= minCenterY && aboveY <= maxCenterY {
            return FloatingSelectionPlacementResult(
                center: CGPoint(x: clampedX, y: aboveY),
                placedAboveSelection: true,
                usedFallback: false
            )
        }

        let belowY = rect.maxY + verticalGap + pillSize.height / 2
        if belowY <= maxCenterY && belowY >= minCenterY {
            return FloatingSelectionPlacementResult(
                center: CGPoint(x: clampedX, y: belowY),
                placedAboveSelection: false,
                usedFallback: false
            )
        }

        return FloatingSelectionPlacementResult(
            center: fallbackCenter,
            placedAboveSelection: false,
            usedFallback: true
        )
    }
}
