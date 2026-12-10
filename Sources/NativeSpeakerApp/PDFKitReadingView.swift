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

#if os(macOS)
struct PDFKitReadingView: NSViewRepresentable {
    let url: URL
    let initialPageIndex: Int
    let revealRequest: PDFPageRevealRequest?
    let onPageChange: (Int) -> Void
    let onSelectionChange: (PDFSelectionSnapshot) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    var onPageCountResolved: (Int) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            initialPageIndex: initialPageIndex,
            onPageChange: onPageChange,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection
        )
    }

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        let document = PDFDocument(url: url)
        pdfView.document = document
        if let pageCount = document?.pageCount, pageCount > 0 {
            let callback = onPageCountResolved
            Task { @MainActor in
                callback(pageCount)
            }
        }
        context.coordinator.observe(pdfView)
        context.coordinator.goToInitialPage(in: pdfView)
        return pdfView
    }

    func updateNSView(_ pdfView: PDFView, context: Context) {
        context.coordinator.onPageChange = onPageChange
        context.coordinator.onSelectionChange = onSelectionChange
        context.coordinator.onOversizedSelection = onOversizedSelection
        if pdfView.document?.documentURL != url {
            let document = PDFDocument(url: url)
            pdfView.document = document
            if let pageCount = document?.pageCount, pageCount > 0 {
                let callback = onPageCountResolved
                Task { @MainActor in
                    callback(pageCount)
                }
            }
            context.coordinator.observe(pdfView)
            context.coordinator.goToPage(initialPageIndex, in: pdfView)
        }
        if let revealRequest {
            context.coordinator.revealPage(revealRequest, in: pdfView)
        }
    }
}
#elseif os(iOS)
struct PDFKitReadingView: UIViewRepresentable {
    let url: URL
    let initialPageIndex: Int
    let revealRequest: PDFPageRevealRequest?
    let onPageChange: (Int) -> Void
    let onSelectionChange: (PDFSelectionSnapshot) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    var onPageCountResolved: (Int) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            initialPageIndex: initialPageIndex,
            onPageChange: onPageChange,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection
        )
    }

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        let document = PDFDocument(url: url)
        pdfView.document = document
        if let pageCount = document?.pageCount, pageCount > 0 {
            let callback = onPageCountResolved
            Task { @MainActor in
                callback(pageCount)
            }
        }
        context.coordinator.observe(pdfView)
        context.coordinator.goToInitialPage(in: pdfView)
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        context.coordinator.onPageChange = onPageChange
        context.coordinator.onSelectionChange = onSelectionChange
        context.coordinator.onOversizedSelection = onOversizedSelection
        if pdfView.document?.documentURL != url {
            let document = PDFDocument(url: url)
            pdfView.document = document
            if let pageCount = document?.pageCount, pageCount > 0 {
                let callback = onPageCountResolved
                Task { @MainActor in
                    callback(pageCount)
                }
            }
            context.coordinator.observe(pdfView)
            context.coordinator.goToPage(initialPageIndex, in: pdfView)
        }
        if let revealRequest {
            context.coordinator.revealPage(revealRequest, in: pdfView)
        }
    }
}
#endif

extension PDFKitReadingView {
    @MainActor
    final class Coordinator: NSObject {
        private var initialPageIndex: Int
        var onPageChange: (Int) -> Void
        var onSelectionChange: (PDFSelectionSnapshot) -> Void
        var onOversizedSelection: (SelectionSizeGuardResult) -> Void
        private weak var observedView: PDFView?
        private var lastRevealedRequestID: UUID?
        #if os(macOS)
        private weak var observedScrollView: NSScrollView?
        private var scrollViewLookupRetryCount = 0
        #endif

        init(
            initialPageIndex: Int,
            onPageChange: @escaping (Int) -> Void,
            onSelectionChange: @escaping (PDFSelectionSnapshot) -> Void,
            onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void
        ) {
            self.initialPageIndex = initialPageIndex
            self.onPageChange = onPageChange
            self.onSelectionChange = onSelectionChange
            self.onOversizedSelection = onOversizedSelection
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        func observe(_ pdfView: PDFView) {
            #if os(macOS)
            if observedView === pdfView, observedScrollView != nil {
                return
            }
            #else
            if observedView === pdfView {
                return
            }
            #endif
            NotificationCenter.default.removeObserver(self, name: .PDFViewSelectionChanged, object: observedView)
            NotificationCenter.default.removeObserver(self, name: .PDFViewPageChanged, object: observedView)
            #if os(macOS)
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
            #if os(macOS)
            observeScrollView(in: pdfView)
            #endif
        }

        @MainActor
        func goToInitialPage(in pdfView: PDFView) {
            goToPage(initialPageIndex, in: pdfView)
        }

        @MainActor
        func goToPage(_ pageIndex: Int, in pdfView: PDFView) {
            guard pageIndex > 0,
                  let page = pdfView.document?.page(at: pageIndex) else {
                return
            }
            pdfView.go(to: page)
            saveCurrentPage(in: pdfView)
        }

        @MainActor
        func revealPage(_ request: PDFPageRevealRequest, in pdfView: PDFView) {
            guard lastRevealedRequestID != request.id else {
                return
            }
            guard let page = pdfView.document?.page(at: request.pageIndex) else {
                return
            }
            lastRevealedRequestID = request.id
            pdfView.go(to: page)
            saveCurrentPage(in: pdfView)
        }

        @MainActor
        @objc private func selectionChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView else {
                return
            }
            saveSelectionPage(in: pdfView)
            guard let selection = pdfView.currentSelection else {
                onSelectionChange(PDFSelectionSnapshot(rawSelection: "", pageIndex: nil, pageContextWindow: nil))
                return
            }
            guard selection.pages.count <= 2 else {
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

            onSelectionChange(
                PDFSelectionSnapshot(
                    rawSelection: selection.string ?? "",
                    pageIndex: primaryPageIndex,
                    pageContextWindow: pageContextWindow
                )
            )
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
            saveCurrentPage(in: pdfView)
        }

        #if os(macOS)
        @MainActor
        @objc private func scrollPositionChanged(_ notification: Notification) {
            guard let scrollView = notification.object as? NSClipView,
                  let pdfView = observedView,
                  scrollView === observedScrollView?.contentView else {
                return
            }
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

        private func saveCurrentPage(in pdfView: PDFView) {
            guard let currentPage = pdfView.currentPage,
                  let pageIndex = pdfView.document?.index(for: currentPage),
                  pageIndex >= 0 else {
                return
            }
            onPageChange(pageIndex)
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
