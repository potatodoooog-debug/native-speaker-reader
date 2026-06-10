import PDFKit
import SwiftUI

#if os(macOS)
struct PDFKitReadingView: NSViewRepresentable {
    let url: URL
    let onSelectionChange: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelectionChange: onSelectionChange)
    }

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        pdfView.document = PDFDocument(url: url)
        context.coordinator.observe(pdfView)
        return pdfView
    }

    func updateNSView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
            context.coordinator.observe(pdfView)
        }
    }
}
#elseif os(iOS)
struct PDFKitReadingView: UIViewRepresentable {
    let url: URL
    let onSelectionChange: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelectionChange: onSelectionChange)
    }

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displaysPageBreaks = true
        pdfView.document = PDFDocument(url: url)
        context.coordinator.observe(pdfView)
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
            context.coordinator.observe(pdfView)
        }
    }
}
#endif

extension PDFKitReadingView {
    final class Coordinator: NSObject {
        private let onSelectionChange: (String) -> Void
        private weak var observedView: PDFView?

        init(onSelectionChange: @escaping (String) -> Void) {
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
            observedView = pdfView
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(selectionChanged(_:)),
                name: .PDFViewSelectionChanged,
                object: pdfView
            )
        }

        @MainActor
        @objc private func selectionChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView else {
                return
            }
            onSelectionChange(pdfView.currentSelection?.string ?? "")
        }
    }
}
