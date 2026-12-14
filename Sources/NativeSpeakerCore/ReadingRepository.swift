import Foundation
import Combine

public enum ReadingRepositoryError: Error, LocalizedError, Equatable, Sendable {
    case emptyDocumentTitle

    public var errorDescription: String? {
        switch self {
        case .emptyDocumentTitle:
            "Please enter a non-empty document title."
        }
    }
}

@MainActor
public protocol ReadingRepository: AnyObject {
    var documents: [ReadingDocument] { get }
    var history: [LookupHistoryItem] { get }

    func refresh() throws
    func addTextDocument(title: String, text: String) throws -> ReadingDocument
    func addImportedDocument(title: String, kind: DocumentKind, text: String, originalURL: URL?) throws -> ReadingDocument
    func findExistingImport(originalFileName: String, fileSize: Int, kind: DocumentKind) -> ReadingDocument?
    func recordLookup(document: ReadingDocument?, request: LookupRequest, result: ExplanationResult) throws -> LookupHistoryItem
    func toggleFavorite(_ item: LookupHistoryItem) throws
    func deleteHistoryItem(_ item: LookupHistoryItem) throws
    func appendFollowUp(_ followUp: ExplanationFollowUp, toHistoryItemID itemID: UUID) throws
    func deleteFollowUp(id followUpID: UUID, fromHistoryItemID itemID: UUID) throws
    func renameDocument(_ document: ReadingDocument, title: String) throws
    func deleteDocument(_ document: ReadingDocument) throws
}

@MainActor
public final class LocalReadingRepository: ObservableObject, ReadingRepository {
    @Published public private(set) var documents: [ReadingDocument] = []
    @Published public private(set) var history: [LookupHistoryItem] = []

    private let fileStore: FileStore
    private let databaseURL: URL

    public init(fileStore: FileStore = .applicationSupportStore()) {
        self.fileStore = fileStore
        self.databaseURL = fileStore.rootDirectory.appending(path: "Library.json")
        loadFromDisk()
    }

    public func refresh() throws {
        loadFromDisk()
    }

    public func addTextDocument(title: String, text: String) throws -> ReadingDocument {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let document = ReadingDocument(
            title: trimmedTitle.isEmpty ? "Untitled Text" : trimmedTitle,
            kind: .text,
            textContent: text
        )
        documents.insert(document, at: 0)
        try saveToDisk()
        return document
    }

    public func addImportedDocument(title: String, kind: DocumentKind, text: String, originalURL: URL?) throws -> ReadingDocument {
        let storedURL = try originalURL.map { try fileStore.copyIntoImports($0) }
        let document = ReadingDocument(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Imported \(kind.displayName)" : title,
            kind: kind,
            fileName: storedURL?.lastPathComponent,
            textContent: text
        )
        documents.insert(document, at: 0)
        try saveToDisk()
        return document
    }

    public func recordLookup(document: ReadingDocument?, request: LookupRequest, result: ExplanationResult) throws -> LookupHistoryItem {
        let item = LookupHistoryItem(
            documentID: document?.id,
            request: request,
            result: result
        )
        history.insert(item, at: 0)
        try saveToDisk()
        return item
    }

    public func toggleFavorite(_ item: LookupHistoryItem) throws {
        guard let index = history.firstIndex(where: { $0.id == item.id }) else {
            return
        }
        objectWillChange.send()
        history[index].isFavorite.toggle()
        try saveToDisk()
    }

    public func deleteHistoryItem(_ item: LookupHistoryItem) throws {
        guard history.contains(where: { $0.id == item.id }) else {
            return
        }

        objectWillChange.send()
        history.removeAll { $0.id == item.id }
        try saveToDisk()
    }

    public func appendFollowUp(_ followUp: ExplanationFollowUp, toHistoryItemID itemID: UUID) throws {
        guard let index = history.firstIndex(where: { $0.id == itemID }) else {
            return
        }
        objectWillChange.send()
        history[index].followUps.append(followUp)
        try saveToDisk()
    }

    public func deleteFollowUp(id followUpID: UUID, fromHistoryItemID itemID: UUID) throws {
        guard let index = history.firstIndex(where: { $0.id == itemID }) else {
            return
        }
        guard history[index].followUps.contains(where: { $0.id == followUpID }) else {
            return
        }
        objectWillChange.send()
        history[index].followUps.removeAll { $0.id == followUpID }
        try saveToDisk()
    }

    public func findExistingImport(originalFileName: String, fileSize: Int, kind: DocumentKind) -> ReadingDocument? {
        let sourceSlug = slugForComparison(originalFileName)
        return documents.first { doc in
            guard doc.kind == kind, let storedName = doc.fileName else { return false }
            guard let storedSize = fileStore.importedFileSize(named: storedName) else { return false }
            guard storedSize == fileSize else { return false }
            let storedSlug = storedNameWithoutUUID(storedName)
            return storedSlug == sourceSlug
        }
    }

    public func renameDocument(_ document: ReadingDocument, title: String) throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ReadingRepositoryError.emptyDocumentTitle
        }
        guard let index = documents.firstIndex(where: { $0.id == document.id }) else {
            return
        }
        objectWillChange.send()
        documents[index].title = trimmed
        documents[index].updatedAt = Date()
        try saveToDisk()
    }

    public func deleteDocument(_ document: ReadingDocument) throws {
        guard documents.contains(where: { $0.id == document.id }) else {
            return
        }

        documents.removeAll { $0.id == document.id }
        try saveToDisk()

        if let fileName = document.fileName {
            try fileStore.removeImportedFile(named: fileName)
        }
        fileStore.removeThumbnail(for: document.id)
    }

    private func loadFromDisk() {
        do {
            guard FileManager.default.fileExists(atPath: databaseURL.path) else {
                documents = []
                history = []
                return
            }
            let data = try Data(contentsOf: databaseURL)
            let snapshot = try JSONDecoder().decode(Snapshot.self, from: data)
            documents = snapshot.documents.sorted { $0.updatedAt > $1.updatedAt }
            history = snapshot.history.sorted { $0.createdAt > $1.createdAt }
        } catch {
            moveCorruptDatabaseAside()
            documents = []
            history = []
        }
    }

    private func saveToDisk() throws {
        try FileManager.default.createDirectory(at: fileStore.rootDirectory, withIntermediateDirectories: true)
        let snapshot = Snapshot(documents: documents, history: history)
        let data = try JSONEncoder.prettyPrinted.encode(snapshot)
        try data.write(to: databaseURL, options: [.atomic])
    }

    private struct Snapshot: Codable {
        var documents: [ReadingDocument]
        var history: [LookupHistoryItem]
    }

    private func slugForComparison(_ fileName: String) -> String {
        let name = URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let slugged = name.unicodeScalars
            .map { allowed.contains($0) ? Character($0) : Character("-") }
            .reduce(into: "") { $0.append($1) }
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return slugged.lowercased()
    }

    private func storedNameWithoutUUID(_ storedFileName: String) -> String {
        let name = URL(fileURLWithPath: storedFileName).deletingPathExtension().lastPathComponent
        guard name.count > 9, name[name.index(name.endIndex, offsetBy: -9)] == "-" else {
            return slugForComparison(storedFileName)
        }
        let withoutSuffix = String(name.dropLast(9))
        return withoutSuffix.lowercased()
    }

    private func moveCorruptDatabaseAside() {
        guard FileManager.default.fileExists(atPath: databaseURL.path) else {
            return
        }

        let backupURL = databaseURL
            .deletingLastPathComponent()
            .appending(path: "Library.corrupt-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(8)).json")

        try? FileManager.default.moveItem(at: databaseURL, to: backupURL)
    }
}

private extension JSONEncoder {
    static var prettyPrinted: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
