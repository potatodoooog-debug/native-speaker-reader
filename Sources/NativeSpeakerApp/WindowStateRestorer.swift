#if os(macOS)
import AppKit
import SwiftUI

struct WindowStateRestorer: NSViewRepresentable {
    let autosaveName: String
    let minimumSize: NSSize

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            configure(window: view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            configure(window: nsView.window)
        }
    }

    private func configure(window: NSWindow?) {
        guard let window else {
            return
        }

        window.minSize = minimumSize
        window.setFrameAutosaveName(autosaveName)
    }
}
#endif
