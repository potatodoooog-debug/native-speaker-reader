import NativeSpeakerCore
import SwiftUI

#if os(macOS)
import AppKit

struct SelectableReadingTextView: NSViewRepresentable {
    let documentID: UUID
    let text: String
    let revealRequest: TextRevealRequest?
    let initialScrollFraction: Double
    let onSelectionChange: (String, String, TextSourceRange) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    let onScrollChange: (Double) -> Void

    init(
        documentID: UUID,
        text: String,
        revealRequest: TextRevealRequest? = nil,
        initialScrollFraction: Double = 0,
        onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
        onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void = { _ in },
        onScrollChange: @escaping (Double) -> Void = { _ in }
    ) {
        self.documentID = documentID
        self.text = text
        self.revealRequest = revealRequest
        self.initialScrollFraction = initialScrollFraction
        self.onSelectionChange = onSelectionChange
        self.onOversizedSelection = onOversizedSelection
        self.onScrollChange = onScrollChange
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            documentID: documentID,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection,
            onScrollChange: onScrollChange
        )
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else {
            return scrollView
        }
        textView.delegate = context.coordinator
        textView.isEditable = false
        textView.isSelectable = true
        textView.allowsUndo = false
        textView.font = .preferredFont(forTextStyle: .body)
        textView.textColor = .labelColor
        textView.backgroundColor = .textBackgroundColor
        textView.textContainerInset = NSSize(width: 34, height: 30)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.string = text
        textView.applyReaderStyle()
        context.coordinator.currentDocumentID = documentID
        context.coordinator.observeScroll(in: scrollView)
        if let revealRequest, revealRequest.documentID == documentID {
            let targetDocumentID = documentID
            DispatchQueue.main.async {
                guard context.coordinator.currentDocumentID == targetDocumentID else {
                    return
                }
                context.coordinator.reveal(revealRequest, in: textView)
            }
        } else {
            let targetDocumentID = documentID
            let targetFraction = initialScrollFraction
            context.coordinator.isRestoringScroll = true
            DispatchQueue.main.async {
                guard context.coordinator.currentDocumentID == targetDocumentID else {
                    return
                }
                context.coordinator.restoreScroll(fraction: targetFraction, in: scrollView)
                context.coordinator.isRestoringScroll = false
            }
        }
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.onSelectionChange = onSelectionChange
        context.coordinator.onOversizedSelection = onOversizedSelection
        context.coordinator.onScrollChange = onScrollChange

        guard let textView = scrollView.documentView as? NSTextView else {
            return
        }
        if context.coordinator.currentDocumentID != documentID || textView.string != text {
            context.coordinator.cancelPendingScrollSave()
            context.coordinator.isRestoringScroll = true
            context.coordinator.clearHighlight(in: textView)
            context.coordinator.currentDocumentID = documentID
            context.coordinator.resetScrollTracking()
            textView.string = text
            textView.applyReaderStyle()

            if revealRequest?.documentID == documentID {
                context.coordinator.isRestoringScroll = false
            } else {
                let targetDocumentID = documentID
                let targetFraction = initialScrollFraction
                DispatchQueue.main.async {
                    guard context.coordinator.currentDocumentID == targetDocumentID else {
                        return
                    }
                    context.coordinator.restoreScroll(fraction: targetFraction, in: scrollView)
                    context.coordinator.isRestoringScroll = false
                }
            }
        }
        if let revealRequest, revealRequest.documentID == documentID {
            context.coordinator.reveal(revealRequest, in: textView)
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var onSelectionChange: (String, String, TextSourceRange) -> Void
        var onOversizedSelection: (SelectionSizeGuardResult) -> Void
        var onScrollChange: (Double) -> Void
        var currentDocumentID: UUID
        var isRestoringScroll = false
        private var lastReportedFraction: Double?
        private var pendingScrollSaveWorkItem: DispatchWorkItem?
        private var lastRevealRequestID: UUID?
        private var highlightedRange: NSRange?
        private var highlightGeneration = UUID()
        private weak var observedClipView: NSClipView?

        init(
            documentID: UUID,
            onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
            onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void,
            onScrollChange: @escaping (Double) -> Void
        ) {
            self.currentDocumentID = documentID
            self.onSelectionChange = onSelectionChange
            self.onOversizedSelection = onOversizedSelection
            self.onScrollChange = onScrollChange
        }

        deinit {
            pendingScrollSaveWorkItem?.cancel()
            NotificationCenter.default.removeObserver(self)
        }

        func cancelPendingScrollSave() {
            pendingScrollSaveWorkItem?.cancel()
            pendingScrollSaveWorkItem = nil
        }

        func resetScrollTracking() {
            lastReportedFraction = nil
        }

        @MainActor
        func observeScroll(in scrollView: NSScrollView) {
            guard observedClipView == nil else { return }
            let clipView = scrollView.contentView
            clipView.postsBoundsChangedNotifications = true
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(scrollViewDidScroll(_:)),
                name: NSView.boundsDidChangeNotification,
                object: clipView
            )
            observedClipView = clipView
        }

        @MainActor
        @objc private func scrollViewDidScroll(_ notification: Notification) {
            guard !isRestoringScroll,
                  let clipView = notification.object as? NSClipView,
                  let scrollView = clipView.superview as? NSScrollView,
                  let documentView = scrollView.documentView else { return }
            let contentHeight = documentView.frame.height - scrollView.contentSize.height
            guard contentHeight > 0 else { return }
            let fraction = max(0, min(1, clipView.bounds.origin.y / contentHeight))
            if let lastReportedFraction, abs(fraction - lastReportedFraction) < 0.005 {
                return
            }
            lastReportedFraction = fraction

            pendingScrollSaveWorkItem?.cancel()
            let saveCallback = onScrollChange
            let workItem = DispatchWorkItem {
                saveCallback(fraction)
            }
            pendingScrollSaveWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: workItem)
        }

        @MainActor
        func restoreScroll(fraction: Double, in scrollView: NSScrollView) {
            guard let documentView = scrollView.documentView else { return }
            documentView.layoutSubtreeIfNeeded()
            let contentHeight = max(0, documentView.frame.height - scrollView.contentSize.height)
            let clamped = max(0, min(1, fraction))
            let yOffset = clamped * contentHeight
            scrollView.contentView.scroll(to: NSPoint(x: 0, y: yOffset))
            scrollView.reflectScrolledClipView(scrollView.contentView)
            lastReportedFraction = clamped
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else {
                return
            }
            let fullText = textView.string as NSString
            let range = textView.selectedRange()
            guard range.length > 0, NSMaxRange(range) <= fullText.length else {
                onSelectionChange("", "", TextSourceRange(location: 0, length: 0))
                return
            }
            let selectionGuard = SelectionSizeGuard()
            let approximateResult = selectionGuard.result(characterCount: range.length)
            guard !approximateResult.isTooLarge else {
                onOversizedSelection(approximateResult)
                return
            }
            let selected = fullText.substring(with: range)
            let guardResult = selectionGuard.result(for: selected)
            guard !guardResult.isTooLarge else {
                onOversizedSelection(guardResult)
                return
            }
            let context = fullText.contextSnippet(around: range)
            onSelectionChange(
                selected,
                context,
                TextSourceRange(location: range.location, length: range.length)
            )
        }

        @MainActor
        func reveal(_ request: TextRevealRequest, in textView: NSTextView) {
            guard request.documentID == currentDocumentID, lastRevealRequestID != request.id else {
                return
            }
            let fullText = textView.string as NSString
            let range = NSRange(location: request.range.location, length: request.range.length)
            guard range.location >= 0, range.length > 0, NSMaxRange(range) <= fullText.length else {
                return
            }

            lastRevealRequestID = request.id
            clearHighlight(in: textView)
            textView.scrollRangeToVisible(range)
            textView.textStorage?.addAttribute(
                .backgroundColor,
                value: NSColor.controlAccentColor.withAlphaComponent(0.22),
                range: range
            )
            highlightedRange = range
            let generation = UUID()
            highlightGeneration = generation
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self, weak textView] in
                guard let self, let textView, self.highlightGeneration == generation else {
                    return
                }
                self.clearHighlight(in: textView)
            }
        }

        @MainActor
        func clearHighlight(in textView: NSTextView) {
            guard let highlightedRange,
                  NSMaxRange(highlightedRange) <= (textView.string as NSString).length else {
                self.highlightedRange = nil
                return
            }
            textView.textStorage?.removeAttribute(.backgroundColor, range: highlightedRange)
            self.highlightedRange = nil
        }
    }
}

private extension NSTextView {
    func applyReaderStyle() {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 4
        paragraphStyle.paragraphSpacing = 14
        paragraphStyle.lineBreakMode = .byWordWrapping

        let font = NSFont.preferredFont(forTextStyle: .body)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraphStyle
        ]
        textStorage?.setAttributes(attributes, range: NSRange(location: 0, length: (string as NSString).length))
        typingAttributes = attributes
    }
}

#elseif os(iOS)
import UIKit

struct SelectableReadingTextView: UIViewRepresentable {
    let documentID: UUID
    let text: String
    let revealRequest: TextRevealRequest?
    let initialScrollFraction: Double
    let onSelectionChange: (String, String, TextSourceRange) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    let onScrollChange: (Double) -> Void

    init(
        documentID: UUID,
        text: String,
        revealRequest: TextRevealRequest? = nil,
        initialScrollFraction: Double = 0,
        onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
        onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void = { _ in },
        onScrollChange: @escaping (Double) -> Void = { _ in }
    ) {
        self.documentID = documentID
        self.text = text
        self.revealRequest = revealRequest
        self.initialScrollFraction = initialScrollFraction
        self.onSelectionChange = onSelectionChange
        self.onOversizedSelection = onOversizedSelection
        self.onScrollChange = onScrollChange
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            documentID: documentID,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection
        )
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.isEditable = false
        textView.isSelectable = true
        textView.font = .preferredFont(forTextStyle: .body)
        textView.textContainerInset = UIEdgeInsets(top: 20, left: 18, bottom: 20, right: 18)
        textView.text = text
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        context.coordinator.onSelectionChange = onSelectionChange
        context.coordinator.onOversizedSelection = onOversizedSelection
        if context.coordinator.currentDocumentID != documentID || textView.text != text {
            context.coordinator.currentDocumentID = documentID
            textView.text = text
        }
        if let revealRequest, revealRequest.documentID == documentID {
            context.coordinator.reveal(revealRequest, in: textView)
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var currentDocumentID: UUID
        var onSelectionChange: (String, String, TextSourceRange) -> Void
        var onOversizedSelection: (SelectionSizeGuardResult) -> Void
        private var lastRevealRequestID: UUID?

        init(
            documentID: UUID,
            onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
            onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void
        ) {
            self.currentDocumentID = documentID
            self.onSelectionChange = onSelectionChange
            self.onOversizedSelection = onOversizedSelection
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            let fullText = textView.text as NSString
            let range = textView.selectedRange
            guard range.length > 0, NSMaxRange(range) <= fullText.length else {
                onSelectionChange("", "", TextSourceRange(location: 0, length: 0))
                return
            }
            let selectionGuard = SelectionSizeGuard()
            let approximateResult = selectionGuard.result(characterCount: range.length)
            guard !approximateResult.isTooLarge else {
                onOversizedSelection(approximateResult)
                return
            }
            let selected = fullText.substring(with: range)
            let guardResult = selectionGuard.result(for: selected)
            guard !guardResult.isTooLarge else {
                onOversizedSelection(guardResult)
                return
            }
            let context = fullText.contextSnippet(around: range)
            onSelectionChange(
                selected,
                context,
                TextSourceRange(location: range.location, length: range.length)
            )
        }

        func reveal(_ request: TextRevealRequest, in textView: UITextView) {
            guard lastRevealRequestID != request.id else {
                return
            }
            let fullText = textView.text as NSString
            let range = NSRange(location: request.range.location, length: request.range.length)
            guard range.location >= 0, range.length > 0, NSMaxRange(range) <= fullText.length else {
                return
            }

            lastRevealRequestID = request.id
            textView.scrollRangeToVisible(range)
        }
    }
}
#endif

private extension NSString {
    func contextSnippet(around range: NSRange, radius: Int = 700) -> String {
        let lower = max(0, range.location - radius)
        let upper = min(length, range.location + range.length + radius)
        return substring(with: NSRange(location: lower, length: upper - lower))
    }
}
