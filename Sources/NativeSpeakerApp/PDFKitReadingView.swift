import NativeSpeakerCore
import PDFKit
import SwiftUI

#if os(macOS)
import AppKit
#endif

struct PDFSelectionSnapshot: Equatable {
    var rawSelection: String
    var pageIndex: Int?
    var pageContextWindow: String?
}

struct PDFOutlineEntry: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let pageIndex: Int
    let depth: Int
}

struct PDFViewportCommand: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case zoomIn
        case zoomOut
        case fitWidth
        case actualSize
    }

    let id: UUID
    let kind: Kind

    init(id: UUID = UUID(), kind: Kind) {
        self.id = id
        self.kind = kind
    }
}

#if os(macOS)
struct PDFKitReadingView: NSViewRepresentable {
    let url: URL
    let initialPageIndex: Int
    let revealRequest: PDFPageRevealRequest?
    var viewportCommand: PDFViewportCommand? = nil
    let onPageChange: (Int) -> Void
    let onSelectionChange: (PDFSelectionSnapshot) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    var onPageCountResolved: (Int) -> Void = { _ in }
    var onOutlineResolved: ([PDFOutlineEntry]) -> Void = { _ in }
    var onZoomStateChange: (CGFloat, Bool) -> Void = { _, _ in }
    var onSelectionOverlayRectChange: (CGRect?) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            initialPageIndex: initialPageIndex,
            onPageChange: onPageChange,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection,
            onZoomStateChange: onZoomStateChange,
            onSelectionOverlayRectChange: onSelectionOverlayRectChange
        )
    }

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        let document = PDFDocument(url: url)
        pdfView.document = document
        emitDocumentMetadata(document, in: pdfView)
        context.coordinator.observe(pdfView)
        context.coordinator.goToInitialPage(in: pdfView)
        return pdfView
    }

    func updateNSView(_ pdfView: PDFView, context: Context) {
        context.coordinator.onPageChange = onPageChange
        context.coordinator.onSelectionChange = onSelectionChange
        context.coordinator.onOversizedSelection = onOversizedSelection
        context.coordinator.onZoomStateChange = onZoomStateChange
        context.coordinator.onSelectionOverlayRectChange = onSelectionOverlayRectChange

        if pdfView.document?.documentURL != url {
            context.coordinator.cancelPendingOverlay()
            context.coordinator.clearOverlayRectAsync()
            let document = PDFDocument(url: url)
            context.coordinator.isUpdatingDocument = true
            pdfView.autoScales = true
            pdfView.document = document
            context.coordinator.isUpdatingDocument = false
            emitDocumentMetadata(document, in: pdfView)
            context.coordinator.observe(pdfView)
            context.coordinator.goToPage(initialPageIndex, in: pdfView, deferPageCallback: true)
        }
        if let revealRequest {
            context.coordinator.revealPage(revealRequest, in: pdfView, deferPageCallback: true)
        }
        if let viewportCommand {
            context.coordinator.applyViewportCommand(viewportCommand, in: pdfView, deferStateCallbacks: true)
        }
    }

    private func emitDocumentMetadata(_ document: PDFDocument?, in pdfView: PDFView) {
        let pageCount = document?.pageCount ?? 0
        let outline = Self.extractOutline(from: document)
        let scale = pdfView.scaleFactor
        let autoScales = pdfView.autoScales
        let pageCountCallback = onPageCountResolved
        let outlineCallback = onOutlineResolved
        let zoomCallback = onZoomStateChange
        Task { @MainActor in
            if pageCount > 0 {
                pageCountCallback(pageCount)
            }
            outlineCallback(outline)
            zoomCallback(scale, autoScales)
        }
    }
}
#elseif os(iOS)
struct PDFKitReadingView: UIViewRepresentable {
    let url: URL
    let initialPageIndex: Int
    let revealRequest: PDFPageRevealRequest?
    var viewportCommand: PDFViewportCommand? = nil
    let onPageChange: (Int) -> Void
    let onSelectionChange: (PDFSelectionSnapshot) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    var onPageCountResolved: (Int) -> Void = { _ in }
    var onOutlineResolved: ([PDFOutlineEntry]) -> Void = { _ in }
    var onZoomStateChange: (CGFloat, Bool) -> Void = { _, _ in }
    var onSelectionOverlayRectChange: (CGRect?) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            initialPageIndex: initialPageIndex,
            onPageChange: onPageChange,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection,
            onZoomStateChange: onZoomStateChange,
            onSelectionOverlayRectChange: onSelectionOverlayRectChange
        )
    }

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        let document = PDFDocument(url: url)
        pdfView.document = document
        emitDocumentMetadata(document, in: pdfView)
        context.coordinator.observe(pdfView)
        context.coordinator.goToInitialPage(in: pdfView)
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        context.coordinator.onPageChange = onPageChange
        context.coordinator.onSelectionChange = onSelectionChange
        context.coordinator.onOversizedSelection = onOversizedSelection
        context.coordinator.onZoomStateChange = onZoomStateChange
        context.coordinator.onSelectionOverlayRectChange = onSelectionOverlayRectChange

        if pdfView.document?.documentURL != url {
            let document = PDFDocument(url: url)
            context.coordinator.isUpdatingDocument = true
            pdfView.autoScales = true
            pdfView.document = document
            context.coordinator.isUpdatingDocument = false
            emitDocumentMetadata(document, in: pdfView)
            context.coordinator.observe(pdfView)
            context.coordinator.goToPage(initialPageIndex, in: pdfView, deferPageCallback: true)
        }
        if let revealRequest {
            context.coordinator.revealPage(revealRequest, in: pdfView, deferPageCallback: true)
        }
        if let viewportCommand {
            context.coordinator.applyViewportCommand(viewportCommand, in: pdfView, deferStateCallbacks: true)
        }
    }

    private func emitDocumentMetadata(_ document: PDFDocument?, in pdfView: PDFView) {
        let pageCount = document?.pageCount ?? 0
        let outline = Self.extractOutline(from: document)
        let scale = pdfView.scaleFactor
        let autoScales = pdfView.autoScales
        let pageCountCallback = onPageCountResolved
        let outlineCallback = onOutlineResolved
        let zoomCallback = onZoomStateChange
        Task { @MainActor in
            if pageCount > 0 {
                pageCountCallback(pageCount)
            }
            outlineCallback(outline)
            zoomCallback(scale, autoScales)
        }
    }
}
#endif

extension PDFKitReadingView {
    @MainActor
    static func extractOutline(from document: PDFDocument?) -> [PDFOutlineEntry] {
        guard let document, let root = document.outlineRoot else {
            return []
        }

        var entries: [PDFOutlineEntry] = []
        let maxDepth = 3
        let maxEntries = 500

        for childIndex in 0..<root.numberOfChildren {
            guard entries.count < maxEntries else { break }
            if let child = root.child(at: childIndex) {
                walkOutline(
                    node: child,
                    depth: 0,
                    document: document,
                    maxDepth: maxDepth,
                    maxEntries: maxEntries,
                    entries: &entries
                )
            }
        }

        return entries
    }

    @MainActor
    private static func walkOutline(
        node: PDFOutline,
        depth: Int,
        document: PDFDocument,
        maxDepth: Int,
        maxEntries: Int,
        entries: inout [PDFOutlineEntry]
    ) {
        guard entries.count < maxEntries, depth <= maxDepth else {
            return
        }

        if depth >= 0 {
            let rawTitle = node.label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let goToAction = node.action as? PDFActionGoTo
            let destinationPage = node.destination?.page ?? goToAction?.destination.page
            if !rawTitle.isEmpty,
               let destinationPage {
                let pageIndex = document.index(for: destinationPage)
                if pageIndex >= 0 {
                    entries.append(
                        PDFOutlineEntry(
                            id: "\(entries.count)-\(pageIndex)-\(rawTitle)",
                            title: rawTitle,
                            pageIndex: pageIndex,
                            depth: depth
                        )
                    )
                }
            }
        }

        guard depth < maxDepth, entries.count < maxEntries else {
            return
        }
        for childIndex in 0..<node.numberOfChildren {
            guard entries.count < maxEntries else { break }
            if let child = node.child(at: childIndex) {
                walkOutline(
                    node: child,
                    depth: depth + 1,
                    document: document,
                    maxDepth: maxDepth,
                    maxEntries: maxEntries,
                    entries: &entries
                )
            }
        }
    }

    @MainActor
    final class Coordinator: NSObject {
        private var initialPageIndex: Int
        var onPageChange: (Int) -> Void
        var onSelectionChange: (PDFSelectionSnapshot) -> Void
        var onOversizedSelection: (SelectionSizeGuardResult) -> Void
        var onZoomStateChange: (CGFloat, Bool) -> Void
        var onSelectionOverlayRectChange: (CGRect?) -> Void
        private weak var observedView: PDFView?
        var isUpdatingDocument = false
        private var lastRevealedRequestID: UUID?
        private var lastHandledViewportCommandID: UUID?
        #if os(macOS)
        private weak var observedScrollView: NSScrollView?
        private var scrollViewLookupRetryCount = 0
        nonisolated(unsafe) private var pendingOverlayWorkItem: DispatchWorkItem?
        private var hasPendingOverlayOnMouseUp = false
        private var hasVisibleOverlay = false
        nonisolated(unsafe) private var mouseUpMonitor: Any?
        #endif

        init(
            initialPageIndex: Int,
            onPageChange: @escaping (Int) -> Void,
            onSelectionChange: @escaping (PDFSelectionSnapshot) -> Void,
            onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void,
            onZoomStateChange: @escaping (CGFloat, Bool) -> Void,
            onSelectionOverlayRectChange: @escaping (CGRect?) -> Void
        ) {
            self.initialPageIndex = initialPageIndex
            self.onPageChange = onPageChange
            self.onSelectionChange = onSelectionChange
            self.onOversizedSelection = onOversizedSelection
            self.onZoomStateChange = onZoomStateChange
            self.onSelectionOverlayRectChange = onSelectionOverlayRectChange
        }

        deinit {
            #if os(macOS)
            pendingOverlayWorkItem?.cancel()
            if let mouseUpMonitor {
                NSEvent.removeMonitor(mouseUpMonitor)
            }
            #endif
            NotificationCenter.default.removeObserver(self)
        }

        func observe(_ pdfView: PDFView) {
            #if os(macOS)
            if observedView === pdfView,
               let observedScrollView,
               observedScrollView === pdfView.descendantScrollView {
                return
            }
            #else
            if observedView === pdfView {
                return
            }
            #endif
            NotificationCenter.default.removeObserver(self, name: .PDFViewSelectionChanged, object: observedView)
            NotificationCenter.default.removeObserver(self, name: .PDFViewPageChanged, object: observedView)
            NotificationCenter.default.removeObserver(self, name: .PDFViewScaleChanged, object: observedView)
            #if os(macOS)
            if let observedView {
                NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: observedView)
            }
            if let observedScrollView {
                NotificationCenter.default.removeObserver(self, name: NSView.boundsDidChangeNotification, object: observedScrollView.contentView)
            }
            observedScrollView = nil
            scrollViewLookupRetryCount = 0
            #endif
            observedView = pdfView
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(selectionChanged(_:)),
                name: .PDFViewSelectionChanged,
                object: pdfView
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(pageChanged(_:)),
                name: .PDFViewPageChanged,
                object: pdfView
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(scaleChanged(_:)),
                name: .PDFViewScaleChanged,
                object: pdfView
            )
            #if os(macOS)
            pdfView.postsFrameChangedNotifications = true
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(pdfViewDidResize(_:)),
                name: NSView.frameDidChangeNotification,
                object: pdfView
            )
            observeScrollView(in: pdfView)
            if mouseUpMonitor == nil {
                mouseUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
                    DispatchQueue.main.async {
                        self?.handleLeftMouseUp()
                    }
                    return event
                }
            }
            #endif
        }

        @MainActor
        func goToInitialPage(in pdfView: PDFView) {
            goToPage(initialPageIndex, in: pdfView, deferPageCallback: true)
        }

        @MainActor
        func goToPage(_ pageIndex: Int, in pdfView: PDFView, deferPageCallback: Bool = false) {
            guard pageIndex > 0,
                  let page = pdfView.document?.page(at: pageIndex) else {
                return
            }
            pdfView.go(to: page)
            saveCurrentPage(in: pdfView, deferCallback: deferPageCallback)
        }

        @MainActor
        func revealPage(_ request: PDFPageRevealRequest, in pdfView: PDFView, deferPageCallback: Bool = false) {
            guard lastRevealedRequestID != request.id else {
                return
            }
            guard let page = pdfView.document?.page(at: request.pageIndex) else {
                return
            }
            lastRevealedRequestID = request.id
            #if os(macOS)
            cancelPendingOverlay()
            clearOverlayRectAsync()
            #endif
            pdfView.go(to: page)
            saveCurrentPage(in: pdfView, deferCallback: deferPageCallback)
        }

        @MainActor
        func applyViewportCommand(_ command: PDFViewportCommand, in pdfView: PDFView, deferStateCallbacks: Bool = false) {
            guard lastHandledViewportCommandID != command.id else {
                return
            }
            lastHandledViewportCommandID = command.id
            #if os(macOS)
            cancelPendingOverlay()
            clearOverlayRectAsync()
            #endif
            switch command.kind {
            case .zoomIn:
                pdfView.autoScales = false
                pdfView.scaleFactor = min(max(pdfView.scaleFactor, 0.25) * 1.15, 4.0)
            case .zoomOut:
                pdfView.autoScales = false
                pdfView.scaleFactor = max(pdfView.scaleFactor / 1.15, 0.25)
            case .fitWidth:
                pdfView.autoScales = true
            case .actualSize:
                pdfView.autoScales = false
                pdfView.scaleFactor = 1.0
            }
            let scale = pdfView.scaleFactor
            let autoScales = pdfView.autoScales
            if deferStateCallbacks {
                Task { @MainActor [weak self] in
                    self?.onZoomStateChange(scale, autoScales)
                }
            } else {
                onZoomStateChange(scale, autoScales)
            }
        }

        @MainActor
        @objc private func scaleChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView else {
                return
            }
            #if os(macOS)
            cancelPendingOverlay(preservingMouseUp: NSEvent.pressedMouseButtons != 0)
            emitOverlayRect(nil)
            #endif
            onZoomStateChange(pdfView.scaleFactor, pdfView.autoScales)
        }

        @MainActor
        @objc private func selectionChanged(_ notification: Notification) {
            guard !isUpdatingDocument,
                  let pdfView = notification.object as? PDFView else {
                return
            }
            saveSelectionPage(in: pdfView)
            guard let selection = pdfView.currentSelection else {
                #if os(macOS)
                cancelPendingOverlay()
                emitOverlayRect(nil)
                #endif
                onSelectionChange(PDFSelectionSnapshot(rawSelection: "", pageIndex: nil, pageContextWindow: nil))
                return
            }
            guard selection.pages.count <= 2 else {
                #if os(macOS)
                cancelPendingOverlay()
                emitOverlayRect(nil)
                #endif
                onOversizedSelection(SelectionSizeGuard().result(characterCount: SelectionSizeGuard.defaultMaximumCharacterCount + 1))
                return
            }

            let sortedIndices: [Int]
            if let document = pdfView.document {
                let rawIndices = selection.pages.compactMap { page -> Int? in
                    let idx = document.index(for: page)
                    return idx >= 0 ? idx : nil
                }
                sortedIndices = Array(Set(rawIndices)).sorted()
            } else {
                sortedIndices = []
            }

            let currentPageIndex: Int?
            if let currentPage = pdfView.currentPage,
               let idx = pdfView.document?.index(for: currentPage),
               idx >= 0 {
                currentPageIndex = idx
            } else {
                currentPageIndex = nil
            }

            let primaryPageIndex = sortedIndices.first ?? currentPageIndex
            let pageContextWindow: String?
            if let document = pdfView.document, !sortedIndices.isEmpty {
                pageContextWindow = Self.buildPageContextWindow(in: document, selectedPageIndices: sortedIndices)
            } else {
                pageContextWindow = nil
            }

            let rawSelection = selection.string ?? ""
            onSelectionChange(
                PDFSelectionSnapshot(
                    rawSelection: rawSelection,
                    pageIndex: primaryPageIndex,
                    pageContextWindow: pageContextWindow
                )
            )

            #if os(macOS)
            let trimmedSelection = rawSelection.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedSelection.isEmpty,
                  !SelectionSizeGuard().result(for: rawSelection).isTooLarge else {
                cancelPendingOverlay()
                emitOverlayRect(nil)
                return
            }

            if NSEvent.pressedMouseButtons != 0 {
                pendingOverlayWorkItem?.cancel()
                pendingOverlayWorkItem = nil
                hasPendingOverlayOnMouseUp = true
                emitOverlayRect(nil)
            } else {
                hasPendingOverlayOnMouseUp = false
                scheduleDebouncedOverlay(in: pdfView)
            }
            #endif
        }

        private static func buildPageContextWindow(in document: PDFDocument, selectedPageIndices: [Int]) -> String? {
            guard let minIndex = selectedPageIndices.first,
                  let maxIndex = selectedPageIndices.last else {
                return nil
            }

            var segments: [String] = []
            if minIndex > 0,
               let previousText = document.page(at: minIndex - 1)?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
               !previousText.isEmpty {
                segments.append(String(previousText.suffix(900)))
            }

            for idx in minIndex...maxIndex {
                if let pageText = document.page(at: idx)?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !pageText.isEmpty {
                    segments.append(pageText)
                }
            }

            if maxIndex + 1 < document.pageCount,
               let nextText = document.page(at: maxIndex + 1)?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
               !nextText.isEmpty {
                segments.append(String(nextText.prefix(900)))
            }

            let joined = segments.joined(separator: "\n\n")
            return joined.isEmpty ? nil : joined
        }

        @MainActor
        @objc private func pageChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView else {
                return
            }
            #if os(macOS)
            cancelPendingOverlay(preservingMouseUp: NSEvent.pressedMouseButtons != 0)
            emitOverlayRect(nil)
            #endif
            saveCurrentPage(in: pdfView)
        }

        #if os(macOS)
        @MainActor
        func cancelPendingOverlay(preservingMouseUp: Bool = false) {
            pendingOverlayWorkItem?.cancel()
            pendingOverlayWorkItem = nil
            if !preservingMouseUp {
                hasPendingOverlayOnMouseUp = false
            }
        }

        @MainActor
        func emitOverlayRect(_ rect: CGRect?) {
            if rect == nil {
                guard hasVisibleOverlay else {
                    return
                }
                hasVisibleOverlay = false
                onSelectionOverlayRectChange(nil)
            } else {
                hasVisibleOverlay = true
                onSelectionOverlayRectChange(rect)
            }
        }

        @MainActor
        func clearOverlayRectAsync() {
            guard hasVisibleOverlay else {
                return
            }
            hasVisibleOverlay = false
            DispatchQueue.main.async { [weak self] in
                self?.onSelectionOverlayRectChange(nil)
            }
        }

        @MainActor
        @objc private func pdfViewDidResize(_ notification: Notification) {
            cancelPendingOverlay(preservingMouseUp: NSEvent.pressedMouseButtons != 0)
            emitOverlayRect(nil)
        }

        @MainActor
        private func handleLeftMouseUp() {
            guard hasPendingOverlayOnMouseUp else {
                return
            }
            hasPendingOverlayOnMouseUp = false
            guard let pdfView = observedView else {
                return
            }
            emitOverlayRect(selectionOverlayRect(in: pdfView))
        }

        @MainActor
        private func scheduleDebouncedOverlay(in pdfView: PDFView) {
            pendingOverlayWorkItem?.cancel()
            let workItem = DispatchWorkItem { [weak self, weak pdfView] in
                Task { @MainActor [weak self, weak pdfView] in
                    guard let self, let pdfView else {
                        return
                    }
                    self.emitOverlayRect(self.selectionOverlayRect(in: pdfView))
                }
            }
            pendingOverlayWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: workItem)
        }

        @MainActor
        private func selectionOverlayRect(in pdfView: PDFView) -> CGRect? {
            guard let selection = pdfView.currentSelection,
                  selection.pages.count <= 2,
                  let rawString = selection.string,
                  !rawString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !SelectionSizeGuard().result(for: rawString).isTooLarge,
                  let primaryPage = selection.pages.first else {
                return nil
            }
            let boundsOnPage = selection.bounds(for: primaryPage)
            guard !boundsOnPage.isNull, !boundsOnPage.isEmpty else {
                return .null
            }
            let inPDFView = pdfView.convert(boundsOnPage, from: primaryPage)
            return overlayRectInTopLeftCoordinates(from: inPDFView, in: pdfView) ?? .null
        }

        @MainActor
        @objc private func scrollPositionChanged(_ notification: Notification) {
            guard let scrollView = notification.object as? NSClipView,
                  let pdfView = observedView,
                  scrollView === observedScrollView?.contentView else {
                return
            }
            cancelPendingOverlay(preservingMouseUp: NSEvent.pressedMouseButtons != 0)
            emitOverlayRect(nil)
            saveCurrentPage(in: pdfView)
        }

        private func observeScrollView(in pdfView: PDFView) {
            guard let scrollView = pdfView.descendantScrollView else {
                guard scrollViewLookupRetryCount < 5 else {
                    return
                }
                scrollViewLookupRetryCount += 1
                DispatchQueue.main.async { [weak self, weak pdfView] in
                    guard let self, let pdfView else {
                        return
                    }
                    self.observeScrollView(in: pdfView)
                }
                return
            }

            observedScrollView = scrollView
            scrollViewLookupRetryCount = 0
            scrollView.contentView.postsBoundsChangedNotifications = true
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(scrollPositionChanged(_:)),
                name: NSView.boundsDidChangeNotification,
                object: scrollView.contentView
            )
        }
        #endif

        private func saveSelectionPage(in pdfView: PDFView) {
            guard let page = pdfView.currentSelection?.pages.first ?? pdfView.currentPage,
                  let pageIndex = pdfView.document?.index(for: page),
                  pageIndex >= 0 else {
                return
            }
            onPageChange(pageIndex)
        }

        private func saveCurrentPage(in pdfView: PDFView, deferCallback: Bool = false) {
            guard let currentPage = pdfView.currentPage,
                  let pageIndex = pdfView.document?.index(for: currentPage),
                  pageIndex >= 0 else {
                return
            }
            if deferCallback {
                Task { @MainActor [weak self] in
                    self?.onPageChange(pageIndex)
                }
            } else {
                onPageChange(pageIndex)
            }
        }
    }
}

#if os(macOS)
private extension PDFView {
    var descendantScrollView: NSScrollView? {
        findDescendantScrollView(in: self)
    }

    private func findDescendantScrollView(in view: NSView) -> NSScrollView? {
        if let scrollView = view as? NSScrollView {
            return scrollView
        }
        for subview in view.subviews {
            if let scrollView = findDescendantScrollView(in: subview) {
                return scrollView
            }
        }
        return nil
    }
}
#endif
