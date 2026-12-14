import Foundation

public enum DocumentKind: String, Codable, CaseIterable, Sendable {
    case text
    case image
    case pdf

    public var displayName: String {
        switch self {
        case .text: "Text"
        case .image: "Screenshot"
        case .pdf: "PDF"
        }
    }
}

public final class ReadingDocument: Codable, Identifiable, Hashable {
    public var id: UUID
    public var title: String
    public var kindRawValue: String
    public var fileName: String?
    public var textContent: String {
        didSet {
            cachedTextMetrics = nil
        }
    }
    public var createdAt: Date
    public var updatedAt: Date
    public var readingProgress: Double

    private var cachedTextMetrics: TextMetrics?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case kindRawValue
        case fileName
        case textContent
        case createdAt
        case updatedAt
        case readingProgress
    }

    public init(
        id: UUID = UUID(),
        title: String,
        kind: DocumentKind,
        fileName: String? = nil,
        textContent: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        readingProgress: Double = 0
    ) {
        self.id = id
        self.title = title
        self.kindRawValue = kind.rawValue
        self.fileName = fileName
        self.textContent = textContent
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.readingProgress = readingProgress
    }

    public var kind: DocumentKind {
        DocumentKind(rawValue: kindRawValue) ?? .text
    }

    public var textMetrics: TextMetrics {
        if let cachedTextMetrics {
            return cachedTextMetrics
        }
        let computed = TextMetrics.analyze(textContent)
        cachedTextMetrics = computed
        return computed
    }

    public static func == (lhs: ReadingDocument, rhs: ReadingDocument) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

public final class LookupHistoryItem: Codable, Identifiable, Hashable {
    public var id: UUID
    public var documentID: UUID?
    public var selectedText: String
    public var surroundingContext: String
    public var documentKindRawValue: String
    public var sourceAnchor: SourceAnchor?
    public var explanationSummary: String
    public var grammarNotes: String
    public var usageScenarios: String
    public var keyPhrases: String
    public var naturalExpressionNotes: String
    public var isFavorite: Bool
    public var createdAt: Date
    public var followUps: [ExplanationFollowUp]

    public init(
        id: UUID = UUID(),
        documentID: UUID?,
        request: LookupRequest,
        result: ExplanationResult,
        isFavorite: Bool = false,
        createdAt: Date = Date(),
        followUps: [ExplanationFollowUp] = []
    ) {
        self.id = id
        self.documentID = documentID
        self.selectedText = request.selectedText
        self.surroundingContext = request.surroundingContext
        self.documentKindRawValue = request.documentKind.rawValue
        self.sourceAnchor = request.sourceAnchor
        self.explanationSummary = result.chineseExplanation
        self.grammarNotes = result.grammarAnalysis
        self.usageScenarios = result.usageScenarios.joined(separator: "\n")
        self.keyPhrases = result.keyPhrases.joined(separator: "\n")
        self.naturalExpressionNotes = result.naturalExpressionNotes
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.followUps = followUps
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case documentID
        case selectedText
        case surroundingContext
        case documentKindRawValue
        case sourceAnchor
        case explanationSummary
        case grammarNotes
        case usageScenarios
        case keyPhrases
        case naturalExpressionNotes
        case isFavorite
        case createdAt
        case followUps
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.documentID = try container.decodeIfPresent(UUID.self, forKey: .documentID)
        self.selectedText = try container.decode(String.self, forKey: .selectedText)
        self.surroundingContext = try container.decode(String.self, forKey: .surroundingContext)
        self.documentKindRawValue = try container.decode(String.self, forKey: .documentKindRawValue)
        self.sourceAnchor = try container.decodeIfPresent(SourceAnchor.self, forKey: .sourceAnchor)
        self.explanationSummary = try container.decode(String.self, forKey: .explanationSummary)
        self.grammarNotes = try container.decode(String.self, forKey: .grammarNotes)
        self.usageScenarios = try container.decode(String.self, forKey: .usageScenarios)
        self.keyPhrases = try container.decode(String.self, forKey: .keyPhrases)
        self.naturalExpressionNotes = try container.decode(String.self, forKey: .naturalExpressionNotes)
        self.isFavorite = try container.decode(Bool.self, forKey: .isFavorite)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        self.followUps = try container.decodeIfPresent([ExplanationFollowUp].self, forKey: .followUps) ?? []
    }

    public var documentKind: DocumentKind {
        DocumentKind(rawValue: documentKindRawValue) ?? .text
    }

    public static func == (lhs: LookupHistoryItem, rhs: LookupHistoryItem) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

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

public struct SourceAnchor: Codable, Equatable, Sendable {
    public var kind: SourceAnchorKind
    public var textRange: TextSourceRange?
    public var pdfPage: PDFSourcePage?
    public var selectedTextFingerprint: String?

    public init(
        kind: SourceAnchorKind,
        textRange: TextSourceRange? = nil,
        pdfPage: PDFSourcePage? = nil,
        selectedTextFingerprint: String? = nil
    ) {
        self.kind = kind
        self.textRange = textRange
        self.pdfPage = pdfPage
        self.selectedTextFingerprint = selectedTextFingerprint
    }

    public static func textRange(_ range: TextSourceRange, selectedText: String) -> SourceAnchor {
        SourceAnchor(
            kind: .textRange,
            textRange: range,
            selectedTextFingerprint: fingerprint(for: selectedText)
        )
    }

    public static func pdfPage(_ pageIndex: Int, selectedText: String) -> SourceAnchor {
        SourceAnchor(
            kind: .pdfPageSearch,
            pdfPage: PDFSourcePage(pageIndex: pageIndex),
            selectedTextFingerprint: fingerprint(for: selectedText)
        )
    }

    public static func fingerprint(for text: String) -> String? {
        let normalized = normalizedText(text)
        guard !normalized.isEmpty else {
            return nil
        }

        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in normalized.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1_099_511_628_211
        }
        return "\(normalized.utf8.count)-\(String(hash, radix: 16))"
    }

    private static func normalizedText(_ text: String) -> String {
        text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .lowercased()
    }
}

public enum SourceAnchorKind: String, Codable, Sendable {
    case textRange
    case pdfPageSearch
}

public struct TextSourceRange: Codable, Equatable, Sendable {
    public var location: Int
    public var length: Int

    public init(location: Int, length: Int) {
        self.location = location
        self.length = length
    }
}

public struct PDFSourcePage: Codable, Equatable, Sendable {
    public var pageIndex: Int

    public init(pageIndex: Int) {
        self.pageIndex = pageIndex
    }
}

public enum SourceAnchorValidator {
    public static func validatedTextRange(
        anchor: SourceAnchor?,
        selectedText: String,
        documentText: String
    ) -> TextSourceRange? {
        guard anchor?.kind == .textRange,
              let range = anchor?.textRange,
              range.location >= 0,
              range.length > 0 else {
            return nil
        }

        let document = documentText as NSString
        let nsRange = NSRange(location: range.location, length: range.length)
        guard NSMaxRange(nsRange) <= document.length else {
            return nil
        }

        let anchoredText = document.substring(with: nsRange)
        let expectedFingerprint = SourceAnchor.fingerprint(for: selectedText)
        guard SourceAnchor.fingerprint(for: anchoredText) == expectedFingerprint else {
            return nil
        }

        if let savedFingerprint = anchor?.selectedTextFingerprint,
           savedFingerprint != expectedFingerprint {
            return nil
        }

        return range
    }
}

public struct ContentChunk: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var documentID: UUID
    public var text: String
    public var rangeLocation: Int
    public var rangeLength: Int

    public init(
        id: UUID = UUID(),
        documentID: UUID,
        text: String,
        rangeLocation: Int,
        rangeLength: Int
    ) {
        self.id = id
        self.documentID = documentID
        self.text = text
        self.rangeLocation = rangeLocation
        self.rangeLength = rangeLength
    }
}

public struct LookupRequest: Codable, Equatable, Sendable {
    public var selectedText: String
    public var surroundingContext: String
    public var documentKind: DocumentKind
    public var sourceAnchor: SourceAnchor?

    public init(
        selectedText: String,
        surroundingContext: String,
        documentKind: DocumentKind,
        sourceAnchor: SourceAnchor? = nil
    ) {
        self.selectedText = selectedText
        self.surroundingContext = surroundingContext
        self.documentKind = documentKind
        self.sourceAnchor = sourceAnchor
    }
}

public struct ExplanationResult: Codable, Equatable, Sendable {
    public var chineseExplanation: String
    public var grammarAnalysis: String
    public var usageScenarios: [String]
    public var keyPhrases: [String]
    public var naturalExpressionNotes: String

    public init(
        chineseExplanation: String,
        grammarAnalysis: String,
        usageScenarios: [String],
        keyPhrases: [String],
        naturalExpressionNotes: String
    ) {
        self.chineseExplanation = chineseExplanation
        self.grammarAnalysis = grammarAnalysis
        self.usageScenarios = usageScenarios
        self.keyPhrases = keyPhrases
        self.naturalExpressionNotes = naturalExpressionNotes
    }

    public static let empty = ExplanationResult(
        chineseExplanation: "",
        grammarAnalysis: "",
        usageScenarios: [],
        keyPhrases: [],
        naturalExpressionNotes: ""
    )
}
