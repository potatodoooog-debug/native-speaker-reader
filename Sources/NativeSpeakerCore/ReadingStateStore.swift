import Foundation

public struct ReadingStateStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func loadLastSelectedDocumentID() -> UUID? {
        guard let value = defaults.string(forKey: Self.lastSelectedDocumentIDKey) else {
            return nil
        }
        return UUID(uuidString: value)
    }

    public func saveLastSelectedDocumentID(_ documentID: UUID?) {
        guard let documentID else {
            defaults.removeObject(forKey: Self.lastSelectedDocumentIDKey)
            return
        }
        defaults.set(documentID.uuidString, forKey: Self.lastSelectedDocumentIDKey)
    }

    public func loadPDFPageIndex(for documentID: UUID) -> Int? {
        pdfPageIndexes()[documentID.uuidString]
    }

    public func savePDFPageIndex(_ pageIndex: Int, for documentID: UUID) {
        guard pageIndex >= 0 else {
            return
        }

        var pageIndexes = pdfPageIndexes()
        pageIndexes[documentID.uuidString] = pageIndex
        savePDFPageIndexes(pageIndexes)
    }

    private func pdfPageIndexes() -> [String: Int] {
        guard let data = defaults.data(forKey: Self.pdfPageIndexesKey),
              let pageIndexes = try? JSONDecoder().decode([String: Int].self, from: data) else {
            return [:]
        }
        return pageIndexes
    }

    private func savePDFPageIndexes(_ pageIndexes: [String: Int]) {
        guard let data = try? JSONEncoder().encode(pageIndexes) else {
            return
        }
        defaults.set(data, forKey: Self.pdfPageIndexesKey)
    }

    public func loadTextScrollFraction(for documentID: UUID) -> Double? {
        textScrollFractions()[documentID.uuidString]
    }

    public func saveTextScrollFraction(_ fraction: Double, for documentID: UUID) {
        let clamped = max(0, min(1, fraction))
        var fractions = textScrollFractions()
        fractions[documentID.uuidString] = clamped
        saveTextScrollFractions(fractions)
    }

    private func textScrollFractions() -> [String: Double] {
        guard let data = defaults.data(forKey: Self.textScrollFractionsKey),
              let fractions = try? JSONDecoder().decode([String: Double].self, from: data) else {
            return [:]
        }
        return fractions
    }

    private func saveTextScrollFractions(_ fractions: [String: Double]) {
        guard let data = try? JSONEncoder().encode(fractions) else {
            return
        }
        defaults.set(data, forKey: Self.textScrollFractionsKey)
    }

    public func loadExpandedSidebarDocumentIDs() -> Set<UUID> {
        guard let data = defaults.data(forKey: Self.expandedSidebarDocumentIDsKey),
              let rawIDs = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        return Set(rawIDs.compactMap(UUID.init(uuidString:)))
    }

    public func saveExpandedSidebarDocumentIDs(_ ids: Set<UUID>) {
        let encoded = ids.map(\.uuidString).sorted()
        guard let data = try? JSONEncoder().encode(encoded) else {
            return
        }
        defaults.set(data, forKey: Self.expandedSidebarDocumentIDsKey)
    }

    public func loadRemovedSourcesExpanded() -> Bool {
        defaults.bool(forKey: Self.removedSourcesExpandedKey)
    }

    public func saveRemovedSourcesExpanded(_ isExpanded: Bool) {
        defaults.set(isExpanded, forKey: Self.removedSourcesExpandedKey)
    }

    public func loadLastOpenedDate(for documentID: UUID) -> Date? {
        guard let timestamp = lastOpenedTimestamps()[documentID.uuidString] else {
            return nil
        }
        return Date(timeIntervalSince1970: timestamp)
    }

    public func saveLastOpenedDate(_ date: Date, for documentID: UUID) {
        var timestamps = lastOpenedTimestamps()
        timestamps[documentID.uuidString] = date.timeIntervalSince1970
        saveLastOpenedTimestamps(timestamps)
    }

    private func lastOpenedTimestamps() -> [String: Double] {
        guard let data = defaults.data(forKey: Self.lastOpenedTimestampsKey),
              let timestamps = try? JSONDecoder().decode([String: Double].self, from: data) else {
            return [:]
        }
        return timestamps
    }

    private func saveLastOpenedTimestamps(_ timestamps: [String: Double]) {
        guard let data = try? JSONEncoder().encode(timestamps) else {
            return
        }
        defaults.set(data, forKey: Self.lastOpenedTimestampsKey)
    }

    public func loadPDFPageCount(for documentID: UUID) -> Int? {
        pdfPageCounts()[documentID.uuidString]
    }

    public func savePDFPageCount(_ pageCount: Int, for documentID: UUID) {
        guard pageCount > 0 else {
            return
        }
        var pageCounts = pdfPageCounts()
        pageCounts[documentID.uuidString] = pageCount
        savePDFPageCounts(pageCounts)
    }

    private func pdfPageCounts() -> [String: Int] {
        guard let data = defaults.data(forKey: Self.pdfPageCountsKey),
              let pageCounts = try? JSONDecoder().decode([String: Int].self, from: data) else {
            return [:]
        }
        return pageCounts
    }

    private func savePDFPageCounts(_ pageCounts: [String: Int]) {
        guard let data = try? JSONEncoder().encode(pageCounts) else {
            return
        }
        defaults.set(data, forKey: Self.pdfPageCountsKey)
    }

    public func removeDocumentState(for documentID: UUID) {
        let key = documentID.uuidString

        var pageIndexes = pdfPageIndexes()
        if pageIndexes.removeValue(forKey: key) != nil {
            savePDFPageIndexes(pageIndexes)
        }

        var pageCounts = pdfPageCounts()
        if pageCounts.removeValue(forKey: key) != nil {
            savePDFPageCounts(pageCounts)
        }

        var fractions = textScrollFractions()
        if fractions.removeValue(forKey: key) != nil {
            saveTextScrollFractions(fractions)
        }

        var timestamps = lastOpenedTimestamps()
        if timestamps.removeValue(forKey: key) != nil {
            saveLastOpenedTimestamps(timestamps)
        }
    }

    public func loadBookshelfDisplayStyle() -> BookshelfDisplayStyle {
        guard let rawValue = defaults.string(forKey: Self.bookshelfDisplayStyleKey),
              let style = BookshelfDisplayStyle(rawValue: rawValue) else {
            return .grid
        }
        return style
    }

    public func saveBookshelfDisplayStyle(_ style: BookshelfDisplayStyle) {
        defaults.set(style.rawValue, forKey: Self.bookshelfDisplayStyleKey)
    }

    public func loadBookshelfSortOrder() -> BookshelfSortOrder {
        guard let rawValue = defaults.string(forKey: Self.bookshelfSortOrderKey),
              let order = BookshelfSortOrder(rawValue: rawValue) else {
            return .recentlyRead
        }
        return order
    }

    public func saveBookshelfSortOrder(_ order: BookshelfSortOrder) {
        defaults.set(order.rawValue, forKey: Self.bookshelfSortOrderKey)
    }

    public func loadReaderPreferences() -> ReaderPreferences {
        guard let data = defaults.data(forKey: Self.readerPreferencesKey),
              let preferences = try? JSONDecoder().decode(ReaderPreferences.self, from: data) else {
            return .default
        }
        return preferences.normalized
    }

    public func saveReaderPreferences(_ preferences: ReaderPreferences) {
        guard let data = try? JSONEncoder().encode(preferences.persistedNormalized) else {
            return
        }
        defaults.set(data, forKey: Self.readerPreferencesKey)
    }

    private static let lastSelectedDocumentIDKey = "NativeSpeakerReader.lastSelectedDocumentID"
    private static let pdfPageIndexesKey = "NativeSpeakerReader.pdfPageIndexesByDocumentID"
    private static let textScrollFractionsKey = "NativeSpeakerReader.textScrollFractionsByDocumentID"
    private static let expandedSidebarDocumentIDsKey = "NativeSpeakerReader.expandedSidebarDocumentIDs"
    private static let removedSourcesExpandedKey = "NativeSpeakerReader.removedSourcesExpanded"
    private static let lastOpenedTimestampsKey = "NativeSpeakerReader.lastOpenedTimestampsByDocumentID"
    private static let pdfPageCountsKey = "NativeSpeakerReader.pdfPageCountsByDocumentID"
    private static let bookshelfDisplayStyleKey = "NativeSpeakerReader.bookshelfDisplayStyle"
    private static let bookshelfSortOrderKey = "NativeSpeakerReader.bookshelfSortOrder"
    private static let readerPreferencesKey = "NativeSpeakerReader.readerPreferences"
}
