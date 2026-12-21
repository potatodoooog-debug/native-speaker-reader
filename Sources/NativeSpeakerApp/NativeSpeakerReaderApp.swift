import NativeSpeakerCore
#if os(macOS)
import AppKit
#endif
import SwiftUI

@main
struct NativeSpeakerReaderApp: App {
    init() {
        #if os(macOS)
        NSApplication.shared.setActivationPolicy(.regular)
        DispatchQueue.main.async {
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .defaultSize(width: 1320, height: 860)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates...") {
                    NotificationCenter.default.post(name: .checkForUpdatesShortcut, object: nil)
                }
            }
            CommandGroup(after: .newItem) {
                Button("Explain Selection") {
                    NotificationCenter.default.post(name: .explainSelectionShortcut, object: nil)
                }
                .keyboardShortcut(.return, modifiers: [.command])

                Button("Listen to Selection") {
                    NotificationCenter.default.post(name: .listenSelectionShortcut, object: nil)
                }
                .keyboardShortcut("l", modifiers: [.option, .command])

                Divider()

                Button("Toggle Bookshelf") {
                    NotificationCenter.default.post(name: .toggleBookshelfShortcut, object: nil)
                }
                .keyboardShortcut("0", modifiers: [.command])
            }
            CommandGroup(after: .sidebar) {
                Button("Toggle Library Sidebar") {
                    NotificationCenter.default.post(name: .toggleLibrarySidebarShortcut, object: nil)
                }
                .keyboardShortcut("\\", modifiers: [.command])

                Button("Toggle Explain Panel") {
                    NotificationCenter.default.post(name: .toggleExplainPanelShortcut, object: nil)
                }
                .keyboardShortcut("\\", modifiers: [.option, .command])

                Button("Toggle Pure Reader") {
                    NotificationCenter.default.post(name: .togglePureReaderShortcut, object: nil)
                }
                .keyboardShortcut("r", modifiers: [.shift, .command])
            }
        }
    }
}

extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
    static let listenSelectionShortcut = Notification.Name("NativeSpeakerListenSelectionShortcut")
    static let checkForUpdatesShortcut = Notification.Name("NativeSpeakerCheckForUpdatesShortcut")
    static let toggleBookshelfShortcut = Notification.Name("NativeSpeakerToggleBookshelfShortcut")
    static let toggleLibrarySidebarShortcut = Notification.Name("NativeSpeakerToggleLibrarySidebarShortcut")
    static let toggleExplainPanelShortcut = Notification.Name("NativeSpeakerToggleExplainPanelShortcut")
    static let togglePureReaderShortcut = Notification.Name("NativeSpeakerTogglePureReaderShortcut")
}
