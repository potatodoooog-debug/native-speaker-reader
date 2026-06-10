import SwiftUI

#if os(macOS)
import AppKit

struct SelectableReadingTextView: NSViewRepresentable {
    let text: String
    let onSelectionChange: (String, String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelectionChange: onSelectionChange)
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
        textView.textContainerInset = NSSize(width: 24, height: 24)
        textView.string = text
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView, textView.string != text else {
            return
        }
        textView.string = text
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        let onSelectionChange: (String, String) -> Void

        init(onSelectionChange: @escaping (String, String) -> Void) {
            self.onSelectionChange = onSelectionChange
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else {
                return
            }
            let fullText = textView.string as NSString
            let range = textView.selectedRange()
            guard range.length > 0, NSMaxRange(range) <= fullText.length else {
                onSelectionChange("", "")
                return
            }
            let selected = fullText.substring(with: range)
            let context = fullText.contextSnippet(around: range)
            onSelectionChange(selected, context)
        }
    }
}

#elseif os(iOS)
import UIKit

struct SelectableReadingTextView: UIViewRepresentable {
    let text: String
    let onSelectionChange: (String, String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelectionChange: onSelectionChange)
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
        if textView.text != text {
            textView.text = text
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        let onSelectionChange: (String, String) -> Void

        init(onSelectionChange: @escaping (String, String) -> Void) {
            self.onSelectionChange = onSelectionChange
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            let fullText = textView.text as NSString
            let range = textView.selectedRange
            guard range.length > 0, NSMaxRange(range) <= fullText.length else {
                onSelectionChange("", "")
                return
            }
            let selected = fullText.substring(with: range)
            let context = fullText.contextSnippet(around: range)
            onSelectionChange(selected, context)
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
