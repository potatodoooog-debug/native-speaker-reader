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
    public var textContent: String
    public var createdAt: Date
    public var updatedAt: Date
    public var readingProgress: Double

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
        TextMetrics.analyze(textContent)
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
    public var explanationSummary: String
    public var grammarNotes: String
    public var usageScenarios: String
    public var keyPhrases: String
    public var naturalExpressionNotes: String
    public var isFavorite: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        documentID: UUID?,
        request: LookupRequest,
        result: ExplanationResult,
        isFavorite: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.documentID = documentID
        self.selectedText = request.selectedText
        self.surroundingContext = request.surroundingContext
        self.documentKindRawValue = request.documentKind.rawValue
        self.explanationSummary = result.chineseExplanation
        self.grammarNotes = result.grammarAnalysis
        self.usageScenarios = result.usageScenarios.joined(separator: "\n")
        self.keyPhrases = result.keyPhrases.joined(separator: "\n")
        self.naturalExpressionNotes = result.naturalExpressionNotes
        self.isFavorite = isFavorite
        self.createdAt = createdAt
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

    public init(selectedText: String, surroundingContext: String, documentKind: DocumentKind) {
        self.selectedText = selectedText
        self.surroundingContext = surroundingContext
        self.documentKind = documentKind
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
