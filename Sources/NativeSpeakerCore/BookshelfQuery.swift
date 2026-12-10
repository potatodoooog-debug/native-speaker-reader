import Foundation

public enum BookshelfFilterKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case all
    case pdf
    case image
    case text

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all: "All"
        case .pdf: "PDF"
        case .image: "Screenshots"
        case .text: "Text"
        }
    }

    public func matches(_ kind: DocumentKind) -> Bool {
        switch self {
        case .all: true
        case .pdf: kind == .pdf
        case .image: kind == .image
        case .text: kind == .text
        }
    }
}

public enum BookshelfSortOrder: String, CaseIterable, Identifiable, Codable, Sendable {
    case recentlyRead
    case recentlyAdded
    case mostFavorited
    case title

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .recentlyRead: "Recently Read"
        case .recentlyAdded: "Recently Added"
        case .mostFavorited: "Most Favorited"
        case .title: "Title"
        }
    }
}

public enum BookshelfDisplayStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case grid
    case list

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .grid: "Grid"
        case .list: "List"
        }
    }
}

public struct BookshelfProgress: Equatable, Sendable {
    public var fraction: Double?
    public var label: String

    public init(fraction: Double?, label: String) {
        self.fraction = fraction
        self.label = label
    }
}

public enum BookshelfProgressFormatter {
    public static func format(
        kind: DocumentKind,
        pdfPageIndex: Int?,
        pdfPageCount: Int?,
        textScrollFraction: Double?
    ) -> BookshelfProgress {
        switch kind {
        case .pdf:
            if let count = pdfPageCount, count > 0 {
                if let idx = pdfPageIndex {
                    let clampedIndex = max(0, idx)
                    let pageNumber = min(clampedIndex + 1, count)
                    if clampedIndex == 0 {
                        return BookshelfProgress(fraction: nil, label: "Page 1 / \(count)")
                    }
                    return BookshelfProgress(
                        fraction: Double(pageNumber) / Double(count),
                        label: "Page \(pageNumber) / \(count)"
                    )
                }
                return BookshelfProgress(
                    fraction: nil,
                    label: "\(count) \(count == 1 ? "page" : "pages")"
                )
            }
            if let idx = pdfPageIndex, idx > 0 {
                return BookshelfProgress(fraction: nil, label: "Page \(idx + 1)")
            }
            return BookshelfProgress(fraction: nil, label: "Not started")

        case .text, .image:
            if let raw = textScrollFraction {
                let clamped = max(0, min(1, raw))
                if clamped >= 0.01 {
                    let pct = Int((clamped * 100).rounded())
                    return BookshelfProgress(fraction: clamped, label: "\(pct)%")
                }
            }
            return BookshelfProgress(fraction: nil, label: "Not started")
        }
    }
}

public enum BookshelfExcerpt {
    public static func make(from text: String, maxLength: Int = 180) -> String {
        let sampleLimit = max(maxLength * 8, 1_200)
        let sample = text.count > sampleLimit ? String(text.prefix(sampleLimit)) : text
        let lines = sample
            .components(separatedBy: .newlines)
            .map { line in
                line.components(separatedBy: .whitespaces)
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
            }
            .filter { !$0.isEmpty }

        let joined = lines.joined(separator: "\n")
        guard joined.count > maxLength, maxLength > 1 else {
            return joined
        }
        let endIndex = joined.index(joined.startIndex, offsetBy: maxLength - 1)
        let prefix = String(joined[..<endIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(prefix)…"
    }
}

public struct BookshelfDocumentSummary: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let kind: DocumentKind
    public let wordCount: Int
    public let createdAt: Date
    public let lastOpenedAt: Date?
    public let favoriteCount: Int
    public let progress: BookshelfProgress
    public let excerpt: String

    public init(
        id: UUID,
        title: String,
        kind: DocumentKind,
        wordCount: Int,
        createdAt: Date,
        lastOpenedAt: Date?,
        favoriteCount: Int,
        progress: BookshelfProgress,
        excerpt: String
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.wordCount = wordCount
        self.createdAt = createdAt
        self.lastOpenedAt = lastOpenedAt
        self.favoriteCount = favoriteCount
        self.progress = progress
        self.excerpt = excerpt
    }
}

public enum BookshelfQuery {
    public static func filterAndSort(
        items: [BookshelfDocumentSummary],
        filter: BookshelfFilterKind,
        searchText: String,
        sortOrder: BookshelfSortOrder
    ) -> [BookshelfDocumentSummary] {
        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = items.filter { item in
            guard filter.matches(item.kind) else {
                return false
            }
            guard !trimmedQuery.isEmpty else {
                return true
            }
            return item.title.localizedCaseInsensitiveContains(trimmedQuery)
                || item.excerpt.localizedCaseInsensitiveContains(trimmedQuery)
        }

        return filtered.sorted { lhs, rhs in
            switch sortOrder {
            case .recentlyRead:
                let lhsActivity = lhs.lastOpenedAt ?? lhs.createdAt
                let rhsActivity = rhs.lastOpenedAt ?? rhs.createdAt
                if lhsActivity != rhsActivity {
                    return lhsActivity > rhsActivity
                }
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt > rhs.createdAt
                }
                return compareTitlesAscending(lhs, rhs)

            case .recentlyAdded:
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt > rhs.createdAt
                }
                return compareTitlesAscending(lhs, rhs)

            case .mostFavorited:
                if lhs.favoriteCount != rhs.favoriteCount {
                    return lhs.favoriteCount > rhs.favoriteCount
                }
                let lhsActivity = lhs.lastOpenedAt ?? lhs.createdAt
                let rhsActivity = rhs.lastOpenedAt ?? rhs.createdAt
                if lhsActivity != rhsActivity {
                    return lhsActivity > rhsActivity
                }
                return compareTitlesAscending(lhs, rhs)

            case .title:
                let titleOrder = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
                if titleOrder != .orderedSame {
                    return titleOrder == .orderedAscending
                }
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt > rhs.createdAt
                }
                return lhs.id.uuidString < rhs.id.uuidString
            }
        }
    }

    private static func compareTitlesAscending(
        _ lhs: BookshelfDocumentSummary,
        _ rhs: BookshelfDocumentSummary
    ) -> Bool {
        let titleOrder = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
        if titleOrder != .orderedSame {
            return titleOrder == .orderedAscending
        }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
