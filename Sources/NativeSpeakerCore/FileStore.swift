import Foundation

public struct FileStore: Sendable {
    public let rootDirectory: URL

    public init(rootDirectory: URL) {
        self.rootDirectory = rootDirectory
    }

    public static func applicationSupportStore() -> FileStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return FileStore(rootDirectory: base.appending(path: "NativeSpeakerReader", directoryHint: .isDirectory))
    }

    public func importsDirectory() throws -> URL {
        let directory = rootDirectory.appending(path: "Imports", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    public func copyIntoImports(_ sourceURL: URL) throws -> URL {
        let directory = try importsDirectory()
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        let pathExtension = sourceURL.pathExtension
        let fileName = "\(slug(baseName))-\(UUID().uuidString.prefix(8))\(pathExtension.isEmpty ? "" : ".\(pathExtension)")"
        let destination = directory.appending(path: fileName)
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destination)
        return destination
    }

    public func importedFileURL(named fileName: String) throws -> URL {
        try importsDirectory().appending(path: safeFileName(fileName))
    }

    public func importedFileSize(named fileName: String) -> Int? {
        guard let url = try? importedFileURL(named: fileName),
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int else {
            return nil
        }
        return size
    }

    public func removeImportedFile(named fileName: String) throws {
        let url = try importedFileURL(named: fileName)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return
        }
        try FileManager.default.removeItem(at: url)
    }

    public func thumbnailsDirectory() throws -> URL {
        let directory = rootDirectory.appending(path: "Thumbnails", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    public func thumbnailURL(for documentID: UUID) throws -> URL {
        try thumbnailsDirectory().appending(path: "\(documentID.uuidString).png")
    }

    public func removeThumbnail(for documentID: UUID) {
        guard let url = try? thumbnailURL(for: documentID),
              FileManager.default.fileExists(atPath: url.path) else {
            return
        }
        try? FileManager.default.removeItem(at: url)
    }

    public func speechCacheDirectory() throws -> URL {
        let directory = rootDirectory.appending(path: "SpeechCache", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func slug(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let scalars = value.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }
        let result = String(scalars).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return result.isEmpty ? "import" : result
    }

    private func safeFileName(_ value: String) -> String {
        let fileName = URL(fileURLWithPath: value).lastPathComponent
        return fileName.isEmpty ? "import" : fileName
    }
}
