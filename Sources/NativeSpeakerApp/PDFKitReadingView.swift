import PDFKit
import SwiftUI

#if os(macOS)
struct PDFKitReadingView: NSViewRepresentable {
    let url: URL
    let initialPageIndex: Int
    let onPageChange: (Int) -> Void
    let onSelectionChange: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            initialPageIndex: initialPageIndex,
            onPageChange: onPageChange,
            onSelectionChange: onSelectionChange
        )
    }

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        pdfView.document = PDFDocument(url: url)
        context.coordinator.observe(pdfView)
        context.coordinator.goToInitialPage(in: pdfView)
        return pdfView
    }

    func updateNSView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
            context.coordinator.observe(pdfView)
            context.coordinator.goToInitialPage(in: pdfView)
        }
    }
}
#elseif os(iOS)
struct PDFKitReadingView: UIViewRepresentable {
    let url: URL
    let initialPageIndex: Int
    let onPageChange: (Int) -> Void
    let onSelectionChange: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            initialPageIndex: initialPageIndex,
            onPageChange: onPageChange,
            onSelectionChange: onSelectionChange
        )
    }

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        pdfView.document = PDFDocument(url: url)
        context.coordinator.observe(pdfView)
        context.coordinator.goToInitialPage(in: pdfView)
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
            context.coordinator.observe(pdfView)
            context.coordinator.goToInitialPage(in: pdfView)
        }
    }
}
#endif

extension PDFKitReadingView {
    final class Coordinator: NSObject {
        private let initialPageIndex: Int
        private let onPageChange: (Int) -> Void
        private let onSelectionChange: (String) -> Void
        private weak var observedView: PDFView?

        init(
            initialPageIndex: Int,
            onPageChange: @escaping (Int) -> Void,
            onSelectionChange: @escaping (String) -> Void
        ) {
            self.initialPageIndex = initialPageIndex
            self.onPageChange = onPageChange
            self.onSelectionChange = onSelectionChange
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        func observe(_ pdfView: PDFView) {
            if observedView === pdfView {
                return
            }
            NotificationCenter.default.removeObserver(self, name: .PDFViewSelectionChanged, object: observedView)
            NotificationCenter.default.removeObserver(self, name: .PDFViewPageChanged, object: observedView)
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
        }

        @MainActor
        func goToInitialPage(in pdfView: PDFView) {
            guard initialPageIndex > 0,
                  let page = pdfView.document?.page(at: initialPageIndex) else {
                return
            }
            pdfView.go(to: page)
        }

        @MainActor
        @objc private func selectionChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView else {
                return
            }
            onSelectionChange(pdfView.currentSelection?.string ?? "")
        }

        @MainActor
        @objc private func pageChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView,
                  let currentPage = pdfView.currentPage,
                  let pageIndex = pdfView.document?.index(for: currentPage),
                  pageIndex >= 0 else {
                return
            }
            onPageChange(pageIndex)
        }
    }
}
