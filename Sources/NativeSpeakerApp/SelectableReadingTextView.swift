import NativeSpeakerCore
import SwiftUI

#if os(macOS)
import AppKit

struct SelectableReadingTextView: NSViewRepresentable {
    let documentID: UUID
    let text: String
    let revealRequest: TextRevealRequest?
    let initialScrollFraction: Double
    let preferences: ReaderPreferences
    let isSelectionOverlayVisible: Bool
    let onSelectionChange: (String, String, TextSourceRange) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    let onScrollChange: (Double) -> Void
    let onSelectionOverlayRectChange: (CGRect?) -> Void

    init(
        documentID: UUID,
        text: String,
        revealRequest: TextRevealRequest? = nil,
        initialScrollFraction: Double = 0,
        preferences: ReaderPreferences = .default,
        isSelectionOverlayVisible: Bool = false,
        onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
        onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void = { _ in },
        onScrollChange: @escaping (Double) -> Void = { _ in },
        onSelectionOverlayRectChange: @escaping (CGRect?) -> Void = { _ in }
    ) {
        self.documentID = documentID
        self.text = text
        self.revealRequest = revealRequest
        self.initialScrollFraction = initialScrollFraction
        self.preferences = preferences
        self.isSelectionOverlayVisible = isSelectionOverlayVisible
        self.onSelectionChange = onSelectionChange
        self.onOversizedSelection = onOversizedSelection
        self.onScrollChange = onScrollChange
        self.onSelectionOverlayRectChange = onSelectionOverlayRectChange
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            documentID: documentID,
            preferences: preferences,
            onSelectionChange: onSelectionChange,
            onOversizedSelection: onOversizedSelection,
            onScrollChange: onScrollChange,
            onSelectionOverlayRectChange: onSelectionOverlayRectChange
        )
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else {
            return scrollView
        }
        textView.isEditable = false
        textView.isSelectable = true
        textView.allowsUndo = false
        textView.textColor = .labelColor
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        context.coordinator.currentDocumentID = documentID
        context.coordinator.isUpdatingTextOrStyle = true
        textView.string = text
        context.coordinator.applyReaderStyle(preferences: preferences, in: scrollView, textView: textView)
        context.coordinator.lastAppliedPreferences = preferences
        context.coordinator.isUpdatingTextOrStyle = false
        textView.delegate = context.coordinator
        context.coordinator.observeScrollAndResize(in: scrollView)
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
        context.coordinator.onSelectionOverlayRectChange = onSelectionOverlayRectChange

        guard let textView = scrollView.documentView as? NSTextView else {
            return
        }
        if context.coordinator.currentDocumentID != documentID || textView.string != text {
            context.coordinator.cancelPendingScrollSave()
            context.coordinator.cancelPendingOverlay()
            context.coordinator.clearOverlayRectAsync()
            context.coordinator.isRestoringScroll = true
            context.coordinator.isUpdatingTextOrStyle = true
            context.coordinator.clearHighlight(in: textView)
            context.coordinator.currentDocumentID = documentID
            context.coordinator.resetScrollTracking()
            textView.string = text
            context.coordinator.applyReaderStyle(preferences: preferences, in: scrollView, textView: textView)
            context.coordinator.lastAppliedPreferences = preferences
            context.coordinator.isUpdatingTextOrStyle = false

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
        } else if context.coordinator.lastAppliedPreferences != preferences {
            let savedOrigin = scrollView.contentView.bounds.origin
            let shouldRefreshVisibleOverlay = isSelectionOverlayVisible
                && context.coordinator.hasVisibleOverlay
                && textView.selectedRange().length > 0
                && NSEvent.pressedMouseButtons == 0
            context.coordinator.isRestoringScroll = true
            context.coordinator.isUpdatingTextOrStyle = true
            context.coordinator.applyReaderStyle(preferences: preferences, in: scrollView, textView: textView)
            context.coordinator.lastAppliedPreferences = preferences
            context.coordinator.isUpdatingTextOrStyle = false
            textView.layoutSubtreeIfNeeded()
            let maxY = max(0, textView.frame.height - scrollView.contentSize.height)
            let clampedY = min(max(0, savedOrigin.y), maxY)
            if abs(scrollView.contentView.bounds.origin.y - clampedY) > 0.5 {
                scrollView.contentView.scroll(to: NSPoint(x: 0, y: clampedY))
                scrollView.reflectScrolledClipView(scrollView.contentView)
            }
            context.coordinator.isRestoringScroll = false

            if shouldRefreshVisibleOverlay {
                DispatchQueue.main.async {
                    context.coordinator.refreshSelectionOverlayNow(in: scrollView, textView: textView)
                }
            }
        }

        if let revealRequest, revealRequest.documentID == documentID {
            context.coordinator.reveal(revealRequest, in: textView)
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var onSelectionChange: (String, String, TextSourceRange) -> Void
        var onOversizedSelection: (SelectionSizeGuardResult) -> Void
        var onScrollChange: (Double) -> Void
        var onSelectionOverlayRectChange: (CGRect?) -> Void
        var currentDocumentID: UUID
        var lastAppliedPreferences: ReaderPreferences?
        var currentPreferences: ReaderPreferences
        var isRestoringScroll = false
        var isUpdatingTextOrStyle = false
        private(set) var hasVisibleOverlay = false
        private var lastReportedFraction: Double?
        nonisolated(unsafe) private var pendingScrollSaveWorkItem: DispatchWorkItem?
        nonisolated(unsafe) private var pendingOverlayWorkItem: DispatchWorkItem?
        private var hasPendingOverlayOnMouseUp = false
        nonisolated(unsafe) private var mouseUpMonitor: Any?
        private var lastRevealRequestID: UUID?
        private var highlightedRange: NSRange?
        private var highlightGeneration = UUID()
        private weak var observedClipView: NSClipView?
        private weak var observedScrollView: NSScrollView?

        init(
            documentID: UUID,
            preferences: ReaderPreferences,
            onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
            onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void,
            onScrollChange: @escaping (Double) -> Void,
            onSelectionOverlayRectChange: @escaping (CGRect?) -> Void
        ) {
            self.currentDocumentID = documentID
            self.currentPreferences = preferences
            self.onSelectionChange = onSelectionChange
            self.onOversizedSelection = onOversizedSelection
            self.onScrollChange = onScrollChange
            self.onSelectionOverlayRectChange = onSelectionOverlayRectChange
        }

        deinit {
            pendingScrollSaveWorkItem?.cancel()
            pendingOverlayWorkItem?.cancel()
            if let mouseUpMonitor {
                NSEvent.removeMonitor(mouseUpMonitor)
            }
            NotificationCenter.default.removeObserver(self)
        }

        func cancelPendingScrollSave() {
            pendingScrollSaveWorkItem?.cancel()
            pendingScrollSaveWorkItem = nil
        }

        func cancelPendingOverlay(preservingMouseUp: Bool = false) {
            pendingOverlayWorkItem?.cancel()
            pendingOverlayWorkItem = nil
            if !preservingMouseUp {
                hasPendingOverlayOnMouseUp = false
            }
        }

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

        func clearOverlayRectAsync() {
            guard hasVisibleOverlay else {
                return
            }
            hasVisibleOverlay = false
            DispatchQueue.main.async { [weak self] in
                self?.onSelectionOverlayRectChange(nil)
            }
        }

        func resetScrollTracking() {
            lastReportedFraction = nil
        }

        @MainActor
        func applyReaderStyle(preferences: ReaderPreferences, in scrollView: NSScrollView, textView: NSTextView) {
            currentPreferences = preferences
            let paperColor = preferences.paperTone.nsColor
            scrollView.drawsBackground = true
            scrollView.backgroundColor = paperColor
            textView.drawsBackground = true
            textView.backgroundColor = paperColor

            updateContainerInsets(in: scrollView, textView: textView, preferences: preferences)

            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.lineSpacing = CGFloat(preferences.lineSpacing.points)
            paragraphStyle.paragraphSpacing = CGFloat(preferences.clampedFontSize * 0.85)
            paragraphStyle.lineBreakMode = .byWordWrapping

            let font = preferences.nsFont
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: paragraphStyle
            ]

            let fullRange = NSRange(location: 0, length: (textView.string as NSString).length)
            textView.textStorage?.beginEditing()
            textView.textStorage?.setAttributes(attributes, range: fullRange)
            if let highlightedRange, NSMaxRange(highlightedRange) <= fullRange.length {
                textView.textStorage?.addAttribute(
                    .backgroundColor,
                    value: NSColor.controlAccentColor.withAlphaComponent(0.22),
                    range: highlightedRange
                )
            }
            textView.textStorage?.endEditing()
            textView.typingAttributes = attributes
        }

        @MainActor
        private func updateContainerInsets(in scrollView: NSScrollView, textView: NSTextView, preferences: ReaderPreferences) {
            let viewportWidth = scrollView.contentView.bounds.width
            let horizontalInset: CGFloat
            if let maxWidth = preferences.contentWidth.maxLineWidth, viewportWidth > 0 {
                horizontalInset = max(36, floor((viewportWidth - CGFloat(maxWidth)) / 2))
            } else {
                horizontalInset = 36
            }
            let targetInset = NSSize(width: horizontalInset, height: 32)
            if textView.textContainerInset != targetInset {
                textView.textContainerInset = targetInset
            }
        }

        @MainActor
        func observeScrollAndResize(in scrollView: NSScrollView) {
            observedScrollView = scrollView
            guard observedClipView == nil else { return }
            let clipView = scrollView.contentView
            clipView.postsBoundsChangedNotifications = true
            clipView.postsFrameChangedNotifications = true
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(scrollViewDidScroll(_:)),
                name: NSView.boundsDidChangeNotification,
                object: clipView
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(clipViewDidResize(_:)),
                name: NSView.frameDidChangeNotification,
                object: clipView
            )
            observedClipView = clipView

            if mouseUpMonitor == nil {
                mouseUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
                    DispatchQueue.main.async {
                        self?.handleLeftMouseUp()
                    }
                    return event
                }
            }
        }

        @MainActor
        @objc private func clipViewDidResize(_ notification: Notification) {
            guard let clipView = notification.object as? NSClipView,
                  let scrollView = clipView.superview as? NSScrollView,
                  let textView = scrollView.documentView as? NSTextView else {
                return
            }
            updateContainerInsets(in: scrollView, textView: textView, preferences: currentPreferences)
            cancelPendingOverlay(preservingMouseUp: NSEvent.pressedMouseButtons != 0)
            emitOverlayRect(nil)
        }

        @MainActor
        @objc private func scrollViewDidScroll(_ notification: Notification) {
            guard !isRestoringScroll else {
                return
            }

            cancelPendingOverlay(preservingMouseUp: NSEvent.pressedMouseButtons != 0)
            emitOverlayRect(nil)

            guard let clipView = notification.object as? NSClipView,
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
            if let textView = documentView as? NSTextView {
                updateContainerInsets(in: scrollView, textView: textView, preferences: currentPreferences)
            }
            documentView.layoutSubtreeIfNeeded()
            let contentHeight = max(0, documentView.frame.height - scrollView.contentSize.height)
            let clamped = max(0, min(1, fraction))
            let yOffset = clamped * contentHeight
            scrollView.contentView.scroll(to: NSPoint(x: 0, y: yOffset))
            scrollView.reflectScrolledClipView(scrollView.contentView)
            lastReportedFraction = clamped
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard !isUpdatingTextOrStyle,
                  let textView = notification.object as? NSTextView else {
                return
            }
            let fullText = textView.string as NSString
            let range = textView.selectedRange()
            guard range.length > 0, NSMaxRange(range) <= fullText.length else {
                cancelPendingOverlay()
                emitOverlayRect(nil)
                onSelectionChange("", "", TextSourceRange(location: 0, length: 0))
                return
            }
            let selectionGuard = SelectionSizeGuard()
            let approximateResult = selectionGuard.result(characterCount: range.length)
            guard !approximateResult.isTooLarge else {
                cancelPendingOverlay()
                emitOverlayRect(nil)
                onOversizedSelection(approximateResult)
                return
            }
            let selected = fullText.substring(with: range)
            let guardResult = selectionGuard.result(for: selected)
            guard !guardResult.isTooLarge else {
                cancelPendingOverlay()
                emitOverlayRect(nil)
                onOversizedSelection(guardResult)
                return
            }
            let context = fullText.contextSnippet(around: range)
            onSelectionChange(
                selected,
                context,
                TextSourceRange(location: range.location, length: range.length)
            )

            guard !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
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
                scheduleDebouncedOverlay(for: textView)
            }
        }

        @MainActor
        private func handleLeftMouseUp() {
            guard hasPendingOverlayOnMouseUp else {
                return
            }
            hasPendingOverlayOnMouseUp = false
            guard let scrollView = observedScrollView,
                  let textView = scrollView.documentView as? NSTextView else {
                return
            }
            refreshSelectionOverlayNow(in: scrollView, textView: textView)
        }

        private func scheduleDebouncedOverlay(for textView: NSTextView) {
            pendingOverlayWorkItem?.cancel()
            let workItem = DispatchWorkItem { [weak self, weak textView] in
                Task { @MainActor [weak self, weak textView] in
                    guard let self,
                          let textView,
                          let scrollView = self.observedScrollView ?? textView.enclosingScrollView else {
                        return
                    }
                    self.refreshSelectionOverlayNow(in: scrollView, textView: textView)
                }
            }
            pendingOverlayWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: workItem)
        }

        @MainActor
        func refreshSelectionOverlayNow(in scrollView: NSScrollView, textView: NSTextView) {
            emitOverlayRect(selectionOverlayRect(in: scrollView, textView: textView))
        }

        @MainActor
        private func selectionOverlayRect(in scrollView: NSScrollView, textView: NSTextView) -> CGRect? {
            let fullText = textView.string as NSString
            let range = textView.selectedRange()
            guard range.length > 0, NSMaxRange(range) <= fullText.length else {
                return nil
            }
            let selectionGuard = SelectionSizeGuard()
            guard !selectionGuard.result(characterCount: range.length).isTooLarge else {
                return nil
            }
            let selected = fullText.substring(with: range)
            guard !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !selectionGuard.result(for: selected).isTooLarge else {
                return nil
            }
            guard let layoutManager = textView.layoutManager,
                  let textContainer = textView.textContainer else {
                return nil
            }
            layoutManager.ensureLayout(forCharacterRange: range)
            let glyphRange = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            guard glyphRange.length > 0 else {
                return .null
            }
            var rectInTextView = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
            let origin = textView.textContainerOrigin
            rectInTextView.origin.x += origin.x
            rectInTextView.origin.y += origin.y

            let rectInScrollView = scrollView.convert(rectInTextView, from: textView)
            return overlayRectInTopLeftCoordinates(from: rectInScrollView, in: scrollView) ?? .null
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

extension ReaderPaperTone {
    var nsColor: NSColor {
        switch self {
        case .system:
            return .textBackgroundColor
        case .warmPaper:
            return NSColor(name: nil) { appearance in
                if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
                    return NSColor(srgbRed: 0.137, green: 0.125, blue: 0.110, alpha: 1.0)
                }
                return NSColor(srgbRed: 0.980, green: 0.965, blue: 0.933, alpha: 1.0)
            }
        case .crisp:
            return NSColor(name: nil) { appearance in
                if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
                    return NSColor(srgbRed: 0.094, green: 0.094, blue: 0.102, alpha: 1.0)
                }
                return NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
            }
        }
    }
}

private extension ReaderPreferences {
    var nsFont: NSFont {
        let size = CGFloat(clampedFontSize)
        let baseFont = NSFont.systemFont(ofSize: size, weight: .regular)
        switch fontFamily {
        case .sans:
            return baseFont
        case .serif:
            if let serifDescriptor = baseFont.fontDescriptor.withDesign(.serif),
               let serifFont = NSFont(descriptor: serifDescriptor, size: size) {
                return serifFont
            }
            return NSFont(name: "Georgia", size: size) ?? baseFont
        }
    }
}

#elseif os(iOS)
import UIKit

struct SelectableReadingTextView: UIViewRepresentable {
    let documentID: UUID
    let text: String
    let revealRequest: TextRevealRequest?
    let initialScrollFraction: Double
    let preferences: ReaderPreferences
    let isSelectionOverlayVisible: Bool
    let onSelectionChange: (String, String, TextSourceRange) -> Void
    let onOversizedSelection: (SelectionSizeGuardResult) -> Void
    let onScrollChange: (Double) -> Void
    let onSelectionOverlayRectChange: (CGRect?) -> Void

    init(
        documentID: UUID,
        text: String,
        revealRequest: TextRevealRequest? = nil,
        initialScrollFraction: Double = 0,
        preferences: ReaderPreferences = .default,
        isSelectionOverlayVisible: Bool = false,
        onSelectionChange: @escaping (String, String, TextSourceRange) -> Void,
        onOversizedSelection: @escaping (SelectionSizeGuardResult) -> Void = { _ in },
        onScrollChange: @escaping (Double) -> Void = { _ in },
        onSelectionOverlayRectChange: @escaping (CGRect?) -> Void = { _ in }
    ) {
        self.documentID = documentID
        self.text = text
        self.revealRequest = revealRequest
        self.initialScrollFraction = initialScrollFraction
        self.preferences = preferences
        self.isSelectionOverlayVisible = isSelectionOverlayVisible
        self.onSelectionChange = onSelectionChange
        self.onOversizedSelection = onOversizedSelection
        self.onScrollChange = onScrollChange
        self.onSelectionOverlayRectChange = onSelectionOverlayRectChange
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
        textView.font = .systemFont(ofSize: CGFloat(preferences.clampedFontSize))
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
