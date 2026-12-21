import NativeSpeakerCore
#if os(macOS)
import AppKit
#endif
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @AppStorage(LayoutPreset.storageKey) private var layoutPresetRawValue = LayoutPreset.balanced.rawValue
    @AppStorage("NativeSpeakerReader.customLayoutProportions") private var customLayoutProportionsRawValue = ""
    @AppStorage("NativeSpeakerReader.isLibrarySidebarVisible") private var isLibraryVisible = true
    @AppStorage("NativeSpeakerReader.isExplainPanelVisible") private var isExplainVisible = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExplainFocus = false
    @State private var prePureReaderPanelState = WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: true)
    @State private var showingTextImport = false
    @State private var showingSettings = false
    @State private var showingUpdateSheet = false
    @State private var pendingOpenUpdateSheetAfterSettings = false
    @State private var showingFileImporter = false
    @State private var toolbarHint: ToolbarHint?
    @State private var draftLayoutProportions: WorkspaceColumnProportions?
    @State private var dragStartWidths: WorkspaceColumnWidths?
    @State private var dragStartProportions: WorkspaceColumnProportions?
    #if os(macOS)
    @State private var escapeKeyMonitor: Any?
    #endif

    var body: some View {
        Group {
            switch viewModel.activeSurface {
            case .bookshelf:
                BookshelfView(
                    viewModel: viewModel,
                    onPasteText: {
                        showingTextImport = true
                    },
                    onImportFile: {
                        showingFileImporter = true
                    }
                )
            case .reader:
                workspace
            }
        }
        .navigationTitle("MurMur Reader")
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                if viewModel.activeSurface == .reader {
                    Button {
                        toggleLibrarySidebar()
                    } label: {
                        Image(systemName: "sidebar.left")
                            .foregroundStyle(isLibraryVisible && !isExplainFocus ? Color.teal : Color.secondary)
                            .contentShape(Rectangle())
                    }
                    .help("Toggle Library Sidebar (⌘\\)")
                    .accessibilityLabel(isLibraryVisible && !isExplainFocus ? "Hide Library Sidebar" : "Show Library Sidebar")
                    .toolbarHint(.toggleLibrary, activeHint: $toolbarHint)

                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            viewModel.openBookshelf()
                        }
                    } label: {
                        ToolbarHintLabel(
                            title: "Bookshelf",
                            systemImage: "books.vertical",
                            hint: .bookshelf,
                            activeHint: $toolbarHint
                        )
                    }
                    .help("Bookshelf (⌘0): view all books, covers, and reading progress.")
                    .accessibilityLabel("Bookshelf")
                    .toolbarHint(.bookshelf, activeHint: $toolbarHint)
                } else {
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            viewModel.openReader()
                        }
                    } label: {
                        ToolbarHintLabel(
                            title: "Reader",
                            systemImage: "book.pages",
                            hint: .reader,
                            activeHint: $toolbarHint
                        )
                    }
                    .disabled(viewModel.selectedDocument == nil)
                    .help("Reader (⌘0): return to the active reading workspace.")
                    .accessibilityLabel("Reader")
                    .toolbarHint(.reader, activeHint: $toolbarHint)
                }
            }
            if viewModel.isDemoMode {
                ToolbarItem {
                    ToolbarHintLabel(
                        title: "Demo",
                        systemImage: "play.circle",
                        hint: .demo,
                        activeHint: $toolbarHint
                    )
                        .foregroundStyle(.secondary)
                        .help("Demo Mode: preview explanations are used until an API key is saved.")
                        .toolbarHint(.demo, activeHint: $toolbarHint)
                }
            }
            if let update = viewModel.availableUpdate {
                ToolbarItem {
                    Button {
                        showingUpdateSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.down.circle.fill")
                                .foregroundStyle(.teal)
                            Text(update.latestVersion.map { "Update \($0)" } ?? "Update")
                        }
                        .font(.caption.weight(.medium))
                    }
                    .help("A MurMur Reader update is available. Click to inspect and install.")
                    .accessibilityLabel("Update available")
                }
            }
            ToolbarItemGroup {
                if viewModel.activeSurface == .reader {
                    layoutMenu
                }
                importActions
                if viewModel.activeSurface == .reader {
                    Button {
                        toggleExplainPanel()
                    } label: {
                        Image(systemName: "sidebar.right")
                            .foregroundStyle(isExplainVisible || isExplainFocus ? Color.teal : Color.secondary)
                            .contentShape(Rectangle())
                    }
                    .help("Toggle Explain Panel (⌥⌘\\)")
                    .accessibilityLabel(isExplainVisible || isExplainFocus ? "Hide Explain Panel" : "Show Explain Panel")
                    .toolbarHint(.toggleExplain, activeHint: $toolbarHint)
                }
            }
        }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.plainText, .text, .pdf, .image],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                viewModel.importFiles(urls, openInReaderWhenFinished: urls.count == 1)
            } else if case .failure(let error) = result {
                viewModel.errorMessage = error.localizedDescription
            }
        }
            .sheet(isPresented: $showingTextImport) {
                ImportTextSheet { title, text in
                    viewModel.addTextDocument(title: title, text: text)
                    showingTextImport = false
                }
            }
            .sheet(isPresented: $showingSettings, onDismiss: {
                if pendingOpenUpdateSheetAfterSettings {
                    pendingOpenUpdateSheetAfterSettings = false
                    showingUpdateSheet = true
                    viewModel.checkForUpdates(userInitiated: true)
                }
            }) {
                SettingsSheet(viewModel: viewModel) {
                    pendingOpenUpdateSheetAfterSettings = true
                }
            }
            .sheet(isPresented: $showingUpdateSheet) {
                UpdateSheet(viewModel: viewModel)
            }
            .alert("Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .overlay(alignment: .bottom) {
                if let feedback = viewModel.importFeedback {
                    ImportFeedbackToast(feedback: feedback)
                        .padding()
                        .task(id: feedback) {
                            try? await Task.sleep(for: .seconds(feedback.kind == .cleanup ? 4 : 2))
                            if viewModel.importFeedback == feedback {
                                viewModel.importFeedback = nil
                            }
                        }
                }
            }
            .overlay(alignment: .topTrailing) {
                if let toolbarHint {
                    ToolbarHintCard(hint: toolbarHint)
                        .padding(.top, 8)
                        .padding(.trailing, 14)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .animation(.easeInOut(duration: 0.16), value: toolbarHint)
            .onReceive(NotificationCenter.default.publisher(for: .explainSelectionShortcut)) { _ in
                guard isReaderShortcutAllowed else { return }
                viewModel.explainSelection()
            }
            .onReceive(NotificationCenter.default.publisher(for: .listenSelectionShortcut)) { _ in
                guard isReaderShortcutAllowed else { return }
                if !viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    viewModel.toggleSpeak(text: viewModel.selectedText, id: "selection")
                } else if viewModel.speechService.isSpeaking || viewModel.speechService.loadingSpeechID != nil {
                    viewModel.stopSpeech()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .toggleLibrarySidebarShortcut)) { _ in
                guard isReaderShortcutAllowed else { return }
                toggleLibrarySidebar()
            }
            .onReceive(NotificationCenter.default.publisher(for: .toggleExplainPanelShortcut)) { _ in
                guard isReaderShortcutAllowed else { return }
                toggleExplainPanel()
            }
            .onReceive(NotificationCenter.default.publisher(for: .togglePureReaderShortcut)) { _ in
                guard isReaderShortcutAllowed else { return }
                togglePureReader()
            }
            .onReceive(NotificationCenter.default.publisher(for: .toggleBookshelfShortcut)) { _ in
                guard !showingSettings,
                      !showingTextImport,
                      !showingUpdateSheet else {
                    return
                }
                withAnimation(.easeInOut(duration: 0.16)) {
                    viewModel.toggleBookshelf()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .checkForUpdatesShortcut)) { _ in
                showingUpdateSheet = true
                viewModel.checkForUpdates(userInitiated: true)
            }
            .onChange(of: viewModel.shouldEnsureSidebarVisibleForReview) { _, shouldEnsure in
                guard shouldEnsure else { return }
                withAnimation(panelAnimation) {
                    isExplainFocus = false
                    isLibraryVisible = true
                }
                viewModel.consumeEnsureSidebarVisibleForReview()
            }
            .onChange(of: viewModel.activeSurface) { _, newSurface in
                toolbarHint = nil
                if newSurface != .reader {
                    viewModel.stopSpeech()
                }
            }
            .onChange(of: viewModel.isExplaining) { _, isExplaining in
                if isExplaining && !isExplainVisible && !isExplainFocus {
                    withAnimation(panelAnimation) {
                        isExplainVisible = true
                    }
                }
            }
            .onChange(of: viewModel.historyDetailOpenToken) { _, _ in
                if viewModel.historyDetailItemID != nil && !isExplainVisible && !isExplainFocus {
                    withAnimation(panelAnimation) {
                        isExplainVisible = true
                    }
                }
            }
            .onAppear {
                installEscapeKeyMonitor()
            }
            .onDisappear {
                removeEscapeKeyMonitor()
            }
            .task {
                await viewModel.checkForUpdatesOnLaunchIfNeeded()
            }
    }

    @ViewBuilder
    private var workspace: some View {
        if isExplainFocus {
            explainFocusWorkspace
        } else {
            readingWorkspace
        }
    }

    private var readingWorkspace: some View {
        GeometryReader { proxy in
            let widths = WorkspaceLayoutCalculator.widths(
                totalWidth: proxy.size.width,
                proportions: activeLayoutProportions,
                constraints: layoutPreset.constraints,
                visibility: panelVisibility
            )
            HStack(spacing: 0) {
                if isLibraryVisible {
                    LibrarySidebar(viewModel: viewModel)
                        .frame(width: widths.sidebar)

                    ColumnResizeHandle(
                        label: "Resize Library",
                        onDrag: { delta in
                            adjustLayout(sidebarDelta: delta, inspectorDelta: 0, totalWidth: proxy.size.width, isStarting: false)
                        },
                        onStart: {
                            beginLayoutDrag(totalWidth: proxy.size.width)
                        },
                        onCommit: {
                            dragStartWidths = nil
                            dragStartProportions = nil
                        }
                    )
                }

                ReaderPane(
                    viewModel: viewModel,
                    onPasteText: {
                        showingTextImport = true
                    },
                    onImportFile: {
                        showingFileImporter = true
                    },
                    onOpenSettings: {
                        showingSettings = true
                    }
                )
                .frame(width: widths.reader)

                if isExplainVisible {
                    ColumnResizeHandle(
                        label: "Resize Explain",
                        onDrag: { delta in
                            adjustLayout(sidebarDelta: 0, inspectorDelta: -delta, totalWidth: proxy.size.width, isStarting: false)
                        },
                        onStart: {
                            beginLayoutDrag(totalWidth: proxy.size.width)
                        },
                        onCommit: {
                            dragStartWidths = nil
                            dragStartProportions = nil
                        }
                    )

                    ExplanationPanel(viewModel: viewModel) {
                        showingSettings = true
                    }
                    .frame(width: widths.inspector)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .animation(panelAnimation, value: panelVisibility)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: layoutPresetRawValue)
        }
    }

    private var explainFocusWorkspace: some View {
        ExplanationPanel(viewModel: viewModel) {
            showingSettings = true
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.opacity.combined(with: .move(edge: .trailing)))
    }

    private var layoutMenu: some View {
        Menu {
            ForEach(LayoutPreset.builtInCases) { preset in
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        draftLayoutProportions = nil
                        layoutPresetRawValue = preset.rawValue
                        isExplainFocus = false
                    }
                } label: {
                    Label(
                        preset.title,
                        systemImage: layoutPreset == preset && !isExplainFocus ? "checkmark" : preset.systemImage
                    )
                }
                .help(preset.helpText)
            }

            Divider()

            Text("Custom Layout")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                withAnimation(panelAnimation) {
                    saveCurrentLayout()
                    isExplainFocus = false
                }
            } label: {
                Label("Save Current Layout", systemImage: "tray.and.arrow.down")
            }
            .help("Save the currently dragged column proportions as Custom.")

            if let customLayoutProportions {
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        draftLayoutProportions = customLayoutProportions
                        layoutPresetRawValue = LayoutPreset.custom.rawValue
                        isExplainFocus = false
                    }
                } label: {
                    Label(
                        LayoutPreset.custom.title,
                        systemImage: layoutPreset == .custom && !isExplainFocus ? "checkmark" : LayoutPreset.custom.systemImage
                    )
                }
                .help(LayoutPreset.custom.helpText)
            } else {
                Label("No Custom Saved", systemImage: "slider.horizontal.3")
                    .foregroundStyle(.secondary)
                    .help("Drag the column handles, then choose Save Current Layout to create Custom.")
            }

            Divider()

            Text("Workspace")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                withAnimation(panelAnimation) {
                    isExplainFocus = false
                    isLibraryVisible = true
                    isExplainVisible = true
                }
            } label: {
                Label(
                    "All Panels",
                    systemImage: !isExplainFocus && panelVisibility.isAllPanelsVisible ? "checkmark" : "rectangle.split.3x1"
                )
            }
            .help("Show Library, Reader, and Explain together.")

            Button {
                togglePureReader()
            } label: {
                Label(
                    "Pure Reader",
                    systemImage: !isExplainFocus && panelVisibility.isPureReader ? "checkmark" : "book.pages"
                )
            }
            .help("Hide both Library and Explain for distraction-free reading (⇧⌘R).")

            Button {
                withAnimation(panelAnimation) {
                    isExplainFocus = true
                }
            } label: {
                Label(
                    "Explain Focus",
                    systemImage: isExplainFocus ? "checkmark" : "sparkles"
                )
            }
            .help("Show Explain as the main full-window workspace for review.")
        } label: {
            ToolbarHintLabel(
                title: "Layout",
                systemImage: isExplainFocus ? "sparkles" : (panelVisibility.isPureReader ? "book.pages" : layoutPreset.systemImage),
                hint: .layout,
                activeHint: $toolbarHint
            )
        }
        .help("Layout: switch column presets or workspace panel modes.")
        .toolbarHint(.layout, activeHint: $toolbarHint)
    }

    private var importActions: some View {
        Group {
            Button {
                showingTextImport = true
            } label: {
                ToolbarHintLabel(
                    title: "Paste Text",
                    systemImage: "doc.text",
                    hint: .pasteText,
                    activeHint: $toolbarHint
                )
            }
            .help("Paste Text: import English text from the clipboard or a text draft.")
            .accessibilityLabel("Paste Text")
            .toolbarHint(.pasteText, activeHint: $toolbarHint)

            Button {
                showingFileImporter = true
            } label: {
                ToolbarHintLabel(
                    title: "Import",
                    systemImage: "square.and.arrow.down",
                    hint: .importFile,
                    activeHint: $toolbarHint
                )
            }
            .help("Import: add a text file, image, screenshot, or PDF.")
            .accessibilityLabel("Import")
            .toolbarHint(.importFile, activeHint: $toolbarHint)

            Button {
                showingSettings = true
            } label: {
                ToolbarHintLabel(
                    title: "Settings",
                    systemImage: "gearshape",
                    hint: .settings,
                    activeHint: $toolbarHint
                )
            }
            .help("Settings: manage AI provider settings, API keys, and connection check.")
            .keyboardShortcut(",", modifiers: .command)
            .accessibilityLabel("Settings")
            .toolbarHint(.settings, activeHint: $toolbarHint)
        }
    }

    private var panelVisibility: WorkspacePanelVisibility {
        WorkspacePanelVisibility(
            isLibraryVisible: isLibraryVisible,
            isExplainVisible: isExplainVisible
        )
    }

    private var panelAnimation: Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.20)
    }

    private var isReaderShortcutAllowed: Bool {
        viewModel.activeSurface == .reader
            && !showingSettings
            && !showingTextImport
            && !showingUpdateSheet
    }

    private var layoutPreset: LayoutPreset {
        LayoutPreset(rawValue: layoutPresetRawValue) ?? .balanced
    }

    private var activeLayoutProportions: WorkspaceColumnProportions {
        if let draftLayoutProportions {
            return draftLayoutProportions.normalized()
        }

        if layoutPreset == .custom, let customLayoutProportions {
            return customLayoutProportions.normalized()
        }

        return layoutPreset.proportions
    }

    private var customLayoutProportions: WorkspaceColumnProportions? {
        WorkspaceColumnProportions(rawValue: customLayoutProportionsRawValue)
    }

    private func toggleLibrarySidebar() {
        withAnimation(panelAnimation) {
            if isExplainFocus {
                isExplainFocus = false
                isLibraryVisible = true
            } else {
                isLibraryVisible.toggle()
            }
        }
    }

    private func toggleExplainPanel() {
        withAnimation(panelAnimation) {
            if isExplainFocus {
                isExplainFocus = false
                isExplainVisible = true
            } else {
                isExplainVisible.toggle()
            }
        }
    }

    private func togglePureReader() {
        withAnimation(panelAnimation) {
            if !isExplainFocus && panelVisibility.isPureReader {
                if prePureReaderPanelState.isPureReader {
                    isLibraryVisible = true
                    isExplainVisible = true
                } else {
                    isLibraryVisible = prePureReaderPanelState.isLibraryVisible
                    isExplainVisible = prePureReaderPanelState.isExplainVisible
                }
            } else {
                if !isExplainFocus && !panelVisibility.isPureReader {
                    prePureReaderPanelState = panelVisibility
                }
                isExplainFocus = false
                isLibraryVisible = false
                isExplainVisible = false
            }
        }
    }

    private func beginLayoutDrag(totalWidth: CGFloat) {
        let startingProportions = activeLayoutProportions
        dragStartProportions = startingProportions
        dragStartWidths = WorkspaceLayoutCalculator.widths(
            totalWidth: totalWidth,
            proportions: startingProportions,
            constraints: layoutPreset.constraints,
            visibility: panelVisibility
        )
    }

    private func adjustLayout(sidebarDelta: CGFloat, inspectorDelta: CGFloat, totalWidth: CGFloat, isStarting: Bool) {
        if isStarting || dragStartWidths == nil {
            beginLayoutDrag(totalWidth: totalWidth)
        }

        let baseProportions = dragStartProportions ?? activeLayoutProportions
        let currentWidths = dragStartWidths ?? WorkspaceLayoutCalculator.widths(
            totalWidth: totalWidth,
            proportions: baseProportions,
            constraints: layoutPreset.constraints,
            visibility: panelVisibility
        )

        draftLayoutProportions = WorkspaceLayoutCalculator.adjustedProportions(
            startWidths: currentWidths,
            baseProportions: baseProportions,
            sidebarDelta: sidebarDelta,
            inspectorDelta: inspectorDelta,
            totalWidth: totalWidth,
            constraints: layoutPreset.constraints,
            visibility: panelVisibility
        )
    }

    private func saveCurrentLayout() {
        let proportions = activeLayoutProportions.normalized()
        customLayoutProportionsRawValue = proportions.rawValue
        draftLayoutProportions = proportions
        dragStartWidths = nil
        dragStartProportions = nil
        layoutPresetRawValue = LayoutPreset.custom.rawValue
        viewModel.importFeedback = .general("Custom layout saved", systemImage: "tray.and.arrow.down")
    }

    private func installEscapeKeyMonitor() {
        #if os(macOS)
        guard escapeKeyMonitor == nil else { return }
        escapeKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.keyCode == 53,
                  event.modifierFlags.intersection([.command, .option, .control]).isEmpty else {
                return event
            }
            let shouldConsume = MainActor.assumeIsolated {
                handleEscapeKeyPress()
            }
            return shouldConsume ? nil : event
        }
        #endif
    }

    private func removeEscapeKeyMonitor() {
        #if os(macOS)
        if let escapeKeyMonitor {
            NSEvent.removeMonitor(escapeKeyMonitor)
            self.escapeKeyMonitor = nil
        }
        #endif
    }

    #if os(macOS)
    private func handleEscapeKeyPress() -> Bool {
        guard viewModel.speechService.isSpeaking || viewModel.speechService.loadingSpeechID != nil,
              !showingSettings,
              !showingTextImport,
              !showingUpdateSheet,
              !showingFileImporter else {
            return false
        }
        let keyWindow = NSApp.keyWindow
        if keyWindow?.sheetParent != nil || keyWindow?.sheets.isEmpty == false {
            return false
        }
        viewModel.stopSpeech()
        let isEditingText = (keyWindow?.firstResponder as? NSTextView)?.isEditable == true
        let hasVisiblePopover = keyWindow?.childWindows?.contains(where: { $0.isVisible }) == true
        return !(isEditingText || hasVisiblePopover)
    }
    #endif
}

private struct ImportFeedbackToast: View {
    var feedback: ImportFeedback

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: feedback.systemImage)
                .font(.body)
                .foregroundStyle(iconColor)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(feedback.title)
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                if !feedback.detail.isEmpty {
                    Text(feedback.detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: 420, alignment: .leading)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary)
        }
    }

    private var iconColor: Color {
        switch feedback.kind {
        case .cleanup:
            .accentColor
        case .general, .importResult:
            .green
        }
    }
}

private struct ToolbarHint: Equatable {
    let title: String
    let detail: String
    let systemImage: String

    static let demo = ToolbarHint(
        title: "Demo Mode",
        detail: "Uses preview explanations until an API key is saved, then live Explain can be tested.",
        systemImage: "play.circle"
    )

    static let toggleLibrary = ToolbarHint(
        title: "Library Sidebar (⌘\\)",
        detail: "Show or hide the left Library and Favorites sidebar.",
        systemImage: "sidebar.left"
    )

    static let toggleExplain = ToolbarHint(
        title: "Explain Panel (⌥⌘\\)",
        detail: "Show or hide the right Explain and History inspector.",
        systemImage: "sidebar.right"
    )

    static let bookshelf = ToolbarHint(
        title: "Bookshelf (⌘0)",
        detail: "Browse all documents with covers, reading progress, and favorite counts.",
        systemImage: "books.vertical"
    )

    static let reader = ToolbarHint(
        title: "Reader (⌘0)",
        detail: "Return to the active reading workspace.",
        systemImage: "book.pages"
    )

    static let layout = ToolbarHint(
        title: "Layout",
        detail: "Switch column presets, toggle Pure Reader (⇧⌘R), or enter Explain Focus.",
        systemImage: "rectangle.split.3x1"
    )

    static let pasteText = ToolbarHint(
        title: "Paste Text",
        detail: "Create a reading document from pasted English text.",
        systemImage: "doc.text"
    )

    static let importFile = ToolbarHint(
        title: "Import",
        detail: "Import text, image, screenshot, or PDF files.",
        systemImage: "square.and.arrow.down"
    )

    static let settings = ToolbarHint(
        title: "Settings",
        detail: "Manage AI provider presets, API keys, and connection check.",
        systemImage: "gearshape"
    )
}

private struct ToolbarHintLabel: View {
    let title: String
    let systemImage: String
    let hint: ToolbarHint
    @Binding var activeHint: ToolbarHint?

    var body: some View {
        Label(title, systemImage: systemImage)
            .contentShape(Rectangle())
            .onHover { hovering in
                activeHint = hovering ? hint : nil
            }
    }
}

private struct ToolbarHintCard: View {
    let hint: ToolbarHint

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: hint.systemImage)
                .frame(width: 22)
                .foregroundStyle(.teal)
            VStack(alignment: .leading, spacing: 3) {
                Text(hint.title)
                    .font(.callout.weight(.semibold))
                Text(hint.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 300, alignment: .leading)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 10)
        .accessibilityElement(children: .combine)
    }
}

private struct ColumnResizeHandle: View {
    let label: String
    let onDrag: (CGFloat) -> Void
    let onStart: () -> Void
    let onCommit: () -> Void
    @State private var isHovering = false
    @State private var isDragging = false

    var body: some View {
        Rectangle()
            .fill(isHovering || isDragging ? Color.teal.opacity(0.5) : Color.secondary.opacity(0.22))
            .frame(width: WorkspaceLayoutCalculator.dividerWidth)
            .contentShape(Rectangle())
            .onHover { hovering in
                isHovering = hovering
                updateCursor(isActive: hovering || isDragging)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                            onStart()
                            updateCursor(isActive: true)
                        }
                        onDrag(value.translation.width)
                    }
                    .onEnded { _ in
                        isDragging = false
                        updateCursor(isActive: isHovering)
                        onCommit()
                    }
            )
            .help("\(label): drag left or right to adjust the column width.")
            .accessibilityLabel(label)
    }

    private func updateCursor(isActive: Bool) {
        #if os(macOS)
        if isActive {
            NSCursor.resizeLeftRight.set()
        } else {
            NSCursor.arrow.set()
        }
        #endif
    }
}

private extension View {
    func toolbarHint(_ hint: ToolbarHint, activeHint: Binding<ToolbarHint?>) -> some View {
        onHover { hovering in
            activeHint.wrappedValue = hovering ? hint : nil
        }
    }
}
