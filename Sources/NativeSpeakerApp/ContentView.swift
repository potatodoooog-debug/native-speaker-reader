import NativeSpeakerCore
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @AppStorage(LayoutPreset.storageKey) private var layoutPresetRawValue = LayoutPreset.balanced.rawValue
    @State private var workspaceMode: WorkspaceMode = .standard
    @State private var splitViewIdentity = UUID()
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
        NavigationSplitView {
            LibrarySidebar(viewModel: viewModel)
                .navigationSplitViewColumnWidth(
                    min: layoutPreset.sidebar.min,
                    ideal: layoutPreset.sidebar.ideal,
                    max: layoutPreset.sidebar.max
                )
        } content: {
            ReaderPane(
                viewModel: viewModel,
                onPasteText: {
                    showingTextImport = true
                },
                onImportFile: {
                    showingFileImporter = true
                }
            )
            .navigationSplitViewColumnWidth(
                min: layoutPreset.reader.min,
                ideal: layoutPreset.reader.ideal,
                max: layoutPreset.reader.max
            )
        } detail: {
            ExplanationPanel(viewModel: viewModel)
                .frame(
                    minWidth: layoutPreset.inspector.min,
                    idealWidth: layoutPreset.inspector.ideal,
                    maxWidth: layoutPreset.inspector.max
                )
                .navigationSplitViewColumnWidth(
                    min: layoutPreset.inspector.min,
                    ideal: layoutPreset.inspector.ideal,
                    max: layoutPreset.inspector.max
                )
        }
        .id(splitViewIdentity)
    }

    private var readerFocusWorkspace: some View {
        NavigationSplitView {
            LibrarySidebar(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 150, ideal: 190, max: 240)
        } detail: {
            ReaderPane(
                viewModel: viewModel,
                onPasteText: {
                    showingTextImport = true
                },
                onImportFile: {
                    showingFileImporter = true
                }
            )
            .navigationSplitViewColumnWidth(min: 760, ideal: 1180, max: 2000)
        }
    }

    private var explainFocusWorkspace: some View {
        ExplanationPanel(viewModel: viewModel)
            .frame(minWidth: 720, maxWidth: .infinity, maxHeight: .infinity)
    }

    private var layoutMenu: some View {
        Menu {
            ForEach(LayoutPreset.allCases) { preset in
                Button {
                    layoutPresetRawValue = preset.rawValue
                    workspaceMode = .standard
                    splitViewIdentity = UUID()
                } label: {
                    Label(preset.title, systemImage: layoutPreset == preset && workspaceMode == .standard ? "checkmark" : preset.systemImage)
                }
            }
        } label: {
            Label("Layout", systemImage: layoutPreset.systemImage)
        }
    }

    private var focusMenu: some View {
        Menu {
            ForEach(WorkspaceMode.allCases) { mode in
                Button {
                    workspaceMode = mode
                    if mode == .standard {
                        splitViewIdentity = UUID()
                    }
                } label: {
                    Label(mode.title, systemImage: workspaceMode == mode ? "checkmark" : mode.systemImage)
                }
            }
        } label: {
            Label("Focus", systemImage: workspaceMode.systemImage)
        }
    }

    private var importActions: some View {
        Group {
            Button {
                showingTextImport = true
            } label: {
                Label("Paste Text", systemImage: "doc.text")
            }

            Button {
                showingFileImporter = true
            } label: {
                Label("Import", systemImage: "square.and.arrow.down")
            }

            Button {
                showingSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        }
    }

    private var layoutPreset: LayoutPreset {
        LayoutPreset(rawValue: layoutPresetRawValue) ?? .balanced
    }
}

private extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
}
