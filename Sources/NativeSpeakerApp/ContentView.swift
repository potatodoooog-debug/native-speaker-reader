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

    var body: some View {
        workspace
            .navigationTitle("Native Speaker Reader")
            .toolbar {
                if viewModel.isDemoMode {
                    ToolbarItem {
                        Label("Demo", systemImage: "play.circle")
                            .foregroundStyle(.secondary)
                            .help("Demo Mode: preview explanations only. OpenAI is not called.")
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
            Label("Layout", systemImage: layoutPreset.systemImage)
        }
        .help("Layout: choose a saved three-column workspace preset.")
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
            Label("Focus", systemImage: workspaceMode.systemImage)
        }
        .help("Focus: temporarily switch between standard, reader-focused, and explain-focused workspaces.")
    }

    private var importActions: some View {
        Group {
            Button {
                showingTextImport = true
            } label: {
                Label("Paste Text", systemImage: "doc.text")
            }
            .help("Paste Text: import English text from the clipboard or a text draft.")

            Button {
                showingFileImporter = true
            } label: {
                Label("Import", systemImage: "square.and.arrow.down")
            }
            .help("Import: add a text file, image, screenshot, or PDF.")

            Button {
                showingSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .help("Settings: manage the OpenAI API key and connection check.")
        }
    }

    private var layoutPreset: LayoutPreset {
        LayoutPreset(rawValue: layoutPresetRawValue) ?? .balanced
    }
}

private extension LayoutPreset {
    func widths(for totalWidth: CGFloat) -> LayoutWidths {
        let dividerSpace: CGFloat = 2
        let availableWidth = max(totalWidth - dividerSpace, sidebar.min + reader.min + inspector.min)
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

        if readerWidth > reader.max {
            readerWidth = reader.max
            let remainingWidth = availableWidth - readerWidth
            let sidebarShare = proportions.sidebar / (proportions.sidebar + proportions.inspector)
            sidebarWidth = (remainingWidth * sidebarShare).clamped(to: sidebar.min...sidebar.max)
            inspectorWidth = (remainingWidth - sidebarWidth).clamped(to: inspector.min...inspector.max)
        }

        return LayoutWidths(
            sidebar: sidebarWidth.rounded(),
            reader: readerWidth.rounded(),
            inspector: inspectorWidth.rounded()
        )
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

private extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
}
