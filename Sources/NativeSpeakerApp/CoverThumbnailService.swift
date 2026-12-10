import Foundation
import NativeSpeakerCore
#if os(macOS)
import AppKit
import ImageIO
import PDFKit
#endif

private struct CoverRenderPayload: Sendable {
    let pngData: Data?
    let pdfPageCount: Int?
}

@MainActor
final class CoverThumbnailService {
    private let fileStore: FileStore
    #if os(macOS)
    private let memoryCache = NSCache<NSString, NSImage>()
    #endif
    private var cachedPDFPageCounts: [UUID: Int] = [:]
    private var inFlightTasks: [UUID: Task<CoverRenderPayload, Never>] = [:]

    init(fileStore: FileStore) {
        self.fileStore = fileStore
        #if os(macOS)
        memoryCache.countLimit = 120
        #endif
    }

    #if os(macOS)
    func cachedImage(for documentID: UUID) -> NSImage? {
        memoryCache.object(forKey: documentID.uuidString as NSString)
    }

    func loadThumbnail(
        for document: ReadingDocument,
        sourceURL: URL?,
        knownPDFPageCount: Int? = nil
    ) async -> (image: NSImage?, pdfPageCount: Int?) {
        guard document.kind != .text else {
            return (nil, nil)
        }

        let documentID = document.id
        let cachedCount = knownPDFPageCount ?? cachedPDFPageCounts[documentID]

        if let cached = memoryCache.object(forKey: documentID.uuidString as NSString),
           document.kind != .pdf || cachedCount != nil {
            return (cached, cachedCount)
        }

        let task: Task<CoverRenderPayload, Never>
        if let existing = inFlightTasks[documentID] {
            task = existing
        } else {
            let fileStore = self.fileStore
            let kind = document.kind
            let needsPageCount = (kind == .pdf && cachedCount == nil)

            let createdTask = Task.detached(priority: .utility) {
                Self.renderOrLoadCoverPayload(
                    documentID: documentID,
                    kind: kind,
                    sourceURL: sourceURL,
                    needsPDFPageCount: needsPageCount,
                    fileStore: fileStore
                )
            }
            inFlightTasks[documentID] = createdTask
            task = createdTask
        }

        let payload = await task.value
        if inFlightTasks[documentID] == task {
            inFlightTasks.removeValue(forKey: documentID)
        }

        guard !task.isCancelled else {
            return (nil, nil)
        }

        if let pageCount = payload.pdfPageCount, pageCount > 0 {
            cachedPDFPageCounts[documentID] = pageCount
        }

        let image: NSImage?
        if let pngData = payload.pngData, let decoded = NSImage(data: pngData) {
            memoryCache.setObject(decoded, forKey: documentID.uuidString as NSString)
            image = decoded
        } else {
            image = memoryCache.object(forKey: documentID.uuidString as NSString)
        }

        return (image, payload.pdfPageCount ?? cachedPDFPageCounts[documentID])
    }

    func invalidate(documentID: UUID) {
        inFlightTasks.removeValue(forKey: documentID)?.cancel()
        memoryCache.removeObject(forKey: documentID.uuidString as NSString)
        cachedPDFPageCounts.removeValue(forKey: documentID)
        fileStore.removeThumbnail(for: documentID)
    }

    private nonisolated static func renderOrLoadCoverPayload(
        documentID: UUID,
        kind: DocumentKind,
        sourceURL: URL?,
        needsPDFPageCount: Bool,
        fileStore: FileStore
    ) -> CoverRenderPayload {
        if Task.isCancelled {
            return CoverRenderPayload(pngData: nil, pdfPageCount: nil)
        }

        let diskCacheURL = try? fileStore.thumbnailURL(for: documentID)
        if let diskCacheURL,
           FileManager.default.fileExists(atPath: diskCacheURL.path),
           let diskData = try? Data(contentsOf: diskCacheURL),
           !diskData.isEmpty {
            var resolvedPageCount: Int?
            if needsPDFPageCount, let sourceURL, FileManager.default.fileExists(atPath: sourceURL.path) {
                let count = PDFDocument(url: sourceURL)?.pageCount ?? 0
                if count > 0 {
                    resolvedPageCount = count
                }
            }
            return CoverRenderPayload(pngData: diskData, pdfPageCount: resolvedPageCount)
        }

        guard let sourceURL, FileManager.default.fileExists(atPath: sourceURL.path) else {
            return CoverRenderPayload(pngData: nil, pdfPageCount: nil)
        }

        switch kind {
        case .text:
            return CoverRenderPayload(pngData: nil, pdfPageCount: nil)

        case .pdf:
            guard let pdfDocument = PDFDocument(url: sourceURL) else {
                return CoverRenderPayload(pngData: nil, pdfPageCount: nil)
            }
            let pageCount = pdfDocument.pageCount > 0 ? pdfDocument.pageCount : nil
            guard !Task.isCancelled, let firstPage = pdfDocument.page(at: 0) else {
                return CoverRenderPayload(pngData: nil, pdfPageCount: pageCount)
            }
            let thumbnailImage = firstPage.thumbnail(of: CGSize(width: 360, height: 480), for: .cropBox)
            guard !Task.isCancelled, let pngData = pngData(from: thumbnailImage) else {
                return CoverRenderPayload(pngData: nil, pdfPageCount: pageCount)
            }
            if let diskCacheURL {
                try? pngData.write(to: diskCacheURL, options: [.atomic])
            }
            return CoverRenderPayload(pngData: pngData, pdfPageCount: pageCount)

        case .image:
            let sourceOptions: [CFString: Any] = [
                kCGImageSourceShouldCache: false
            ]
            guard let imageSource = CGImageSourceCreateWithURL(sourceURL as CFURL, sourceOptions as CFDictionary) else {
                return CoverRenderPayload(pngData: nil, pdfPageCount: nil)
            }
            let thumbnailOptions: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 480
            ]
            guard !Task.isCancelled,
                  let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, thumbnailOptions as CFDictionary) else {
                return CoverRenderPayload(pngData: nil, pdfPageCount: nil)
            }
            guard !Task.isCancelled,
                  let pngData = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:]) else {
                return CoverRenderPayload(pngData: nil, pdfPageCount: nil)
            }
            if let diskCacheURL {
                try? pngData.write(to: diskCacheURL, options: [.atomic])
            }
            return CoverRenderPayload(pngData: pngData, pdfPageCount: nil)
        }
    }

    private nonisolated static func pngData(from image: NSImage) -> Data? {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
        }
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData) else {
            return nil
        }
        return bitmapRep.representation(using: .png, properties: [:])
    }
    #else
    func loadThumbnail(
        for document: ReadingDocument,
        sourceURL: URL?,
        knownPDFPageCount: Int? = nil
    ) async -> (image: AnyObject?, pdfPageCount: Int?) {
        (nil, nil)
    }

    func invalidate(documentID: UUID) {
        inFlightTasks.removeValue(forKey: documentID)?.cancel()
        cachedPDFPageCounts.removeValue(forKey: documentID)
        fileStore.removeThumbnail(for: documentID)
    }
    #endif
}
