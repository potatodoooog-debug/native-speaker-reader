import NativeSpeakerCore
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @AppStorage(LayoutPreset.storageKey) private var layoutPresetRawValue = LayoutPreset.balanced.rawValue
    @State private var workspaceMode: WorkspaceMode = .standard
    @State private var showingTextImport = false
    @State private var showingSettings = false
    @State private var showingFileImporter = false
    @State private var toolbarHint: ToolbarHint?

    var body: some View {
        workspace
            .navigationTitle("Native Speaker Reader")
            .toolbar {
                if viewModel.isDemoMode {
                    ToolbarItem {
                        ToolbarHintLabel(
                            title: "Demo",
                            systemImage: "play.circle",
                            hint: .demo,
                            activeHint: $toolbarHint
                        )
                            .foregroundStyle(.secondary)
                            .help("Demo Mode: preview explanations only. OpenAI is not called.")
                            .toolbarHint(.demo, activeHint: $toolbarHint)
                    }
                }
                ToolbarItemGroup {
                    layoutMenu
                    focusMenu
                    importActions
                }
            }
            .fileImporter(
                isPresented: $showingFileImporter,
                allowedContentTypes: [.plainText, .text, .pdf, .image],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    viewModel.importFile(url)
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
            .sheet(isPresented: $showingSettings) {
                SettingsSheet(viewModel: viewModel)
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
                if let statusMessage = viewModel.statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding()
                        .task {
                            try? await Task.sleep(for: .seconds(2))
                            viewModel.statusMessage = nil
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
                viewModel.explainSelection()
            }
    }

    @ViewBuilder
    private var workspace: some View {
        switch workspaceMode {
        case .standard:
            standardWorkspace
        case .readerFocus:
            readerFocusWorkspace
        case .explainFocus:
            explainFocusWorkspace
        }
    }

    private var standardWorkspace: some View {
        GeometryReader { proxy in
            let widths = layoutPreset.widths(for: proxy.size.width)
            HStack(spacing: 0) {
                LibrarySidebar(viewModel: viewModel)
                    .frame(width: widths.sidebar)

                Divider()

                ReaderPane(
                    viewModel: viewModel,
                    onPasteText: {
                        showingTextImport = true
                    },
                    onImportFile: {
                        showingFileImporter = true
                    }
                )
                .frame(width: widths.reader)

                Divider()

                ExplanationPanel(viewModel: viewModel)
                    .frame(width: widths.inspector)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .animation(.easeInOut(duration: 0.24), value: layoutPresetRawValue)
        }
    }

    private var readerFocusWorkspace: some View {
        GeometryReader { proxy in
            let sidebarWidth = min(max(proxy.size.width * 0.14, 170), 250)
            HStack(spacing: 0) {
                LibrarySidebar(viewModel: viewModel)
                    .frame(width: sidebarWidth)

                Divider()

                ReaderPane(
                    viewModel: viewModel,
                    onPasteText: {
                        showingTextImport = true
                    },
                    onImportFile: {
                        showingFileImporter = true
                    }
                )
                .frame(width: max(proxy.size.width - sidebarWidth - 1, 640))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .transition(.opacity.combined(with: .move(edge: .trailing)))
        }
    }

    private var explainFocusWorkspace: some View {
        ExplanationPanel(viewModel: viewModel)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity.combined(with: .move(edge: .trailing)))
    }

    private var layoutMenu: some View {
        Menu {
            ForEach(LayoutPreset.allCases) { preset in
                Button {
                    withAnimation(.easeInOut(duration: 0.24)) {
                        layoutPresetRawValue = preset.rawValue
                        workspaceMode = .standard
                    }
                } label: {
                    Label(
                        preset.title,
                        systemImage: layoutPreset == preset && workspaceMode == .standard ? "checkmark" : preset.systemImage
                    )
                }
                .help(preset.helpText)
            }
        } label: {
            ToolbarHintLabel(
                title: "Layout",
                systemImage: layoutPreset.systemImage,
                hint: .layout,
                activeHint: $toolbarHint
            )
        }
        .help("Layout: choose a saved three-column workspace preset.")
        .toolbarHint(.layout, activeHint: $toolbarHint)
    }

    private var focusMenu: some View {
        Menu {
            ForEach(WorkspaceMode.allCases) { mode in
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        workspaceMode = mode
                    }
                } label: {
                    Label(
                        mode.title,
                        systemImage: workspaceMode == mode ? "checkmark" : mode.systemImage
                    )
                }
                .help(mode.helpText)
            }
        } label: {
            ToolbarHintLabel(
                title: "Focus",
                systemImage: workspaceMode.systemImage,
                hint: .focus,
                activeHint: $toolbarHint
            )
        }
        .help("Focus: temporarily switch between standard, reader-focused, and explain-focused workspaces.")
        .toolbarHint(.focus, activeHint: $toolbarHint)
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
            .help("Settings: manage the OpenAI API key and connection check.")
            .toolbarHint(.settings, activeHint: $toolbarHint)
        }
    }

    private var layoutPreset: LayoutPreset {
        LayoutPreset(rawValue: layoutPresetRawValue) ?? .balanced
    }
}

private extension LayoutPreset {
    func widths(for totalWidth: CGFloat) -> LayoutWidths {
        let dividerSpace: CGFloat = 2
        let minimumWidth = sidebar.min + reader.min + inspector.min
        let availableWidth = max(totalWidth - dividerSpace, minimumWidth)
        let proportions = proportions

        var sidebarWidth = (availableWidth * proportions.sidebar).clamped(to: sidebar.min...sidebar.max)
        var inspectorWidth = (availableWidth * proportions.inspector).clamped(to: inspector.min...inspector.max)
        var readerWidth = availableWidth - sidebarWidth - inspectorWidth

        if readerWidth < reader.min {
            let shortage = reader.min - readerWidth
            let inspectorReduction = min(shortage, inspectorWidth - inspector.min)
            inspectorWidth -= inspectorReduction

            let remainingShortage = shortage - inspectorReduction
            let sidebarReduction = min(remainingShortage, sidebarWidth - sidebar.min)
            sidebarWidth -= sidebarReduction
            readerWidth = availableWidth - sidebarWidth - inspectorWidth
        }

        return LayoutWidths(
            sidebar: sidebarWidth.rounded(),
            reader: readerWidth.rounded(),
            inspector: inspectorWidth.rounded()
        )
    }
}

private struct ToolbarHint: Equatable {
    let title: String
    let detail: String
    let systemImage: String

    static let demo = ToolbarHint(
        title: "Demo Mode",
        detail: "Uses preview explanations only. OpenAI is not called.",
        systemImage: "play.circle"
    )

    static let layout = ToolbarHint(
        title: "Layout",
        detail: "Switch saved three-column presets for reading, balance, review, or compact work.",
        systemImage: "rectangle.split.3x1"
    )

    static let focus = ToolbarHint(
        title: "Focus",
        detail: "Temporarily hide panels for focused reading or explanation review.",
        systemImage: "scope"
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
        detail: "Manage the OpenAI API key and connection check.",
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

private struct LayoutWidths {
    let sidebar: CGFloat
    let reader: CGFloat
    let inspector: CGFloat
}

private extension Comparable {
    func clamped(to limits: ClosedRange<Self>) -> Self {
        min(max(self, limits.lowerBound), limits.upperBound)
    }
}

private extension View {
    func toolbarHint(_ hint: ToolbarHint, activeHint: Binding<ToolbarHint?>) -> some View {
        onHover { hovering in
            activeHint.wrappedValue = hovering ? hint : nil
        }
    }
}

private extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
}
