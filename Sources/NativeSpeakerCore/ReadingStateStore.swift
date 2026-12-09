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

    private static let lastSelectedDocumentIDKey = "NativeSpeakerReader.lastSelectedDocumentID"
    private static let pdfPageIndexesKey = "NativeSpeakerReader.pdfPageIndexesByDocumentID"
    private static let textScrollFractionsKey = "NativeSpeakerReader.textScrollFractionsByDocumentID"
    private static let expandedSidebarDocumentIDsKey = "NativeSpeakerReader.expandedSidebarDocumentIDs"
    private static let removedSourcesExpandedKey = "NativeSpeakerReader.removedSourcesExpanded"
}
