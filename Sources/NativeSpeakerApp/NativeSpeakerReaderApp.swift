import NativeSpeakerCore
import SwiftUI

@main
struct NativeSpeakerReaderApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Explain Selection") {
                    NotificationCenter.default.post(name: .explainSelectionShortcut, object: nil)
                }
                .keyboardShortcut(.return, modifiers: [.command])
            }
        }
    }
}

private extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
}
