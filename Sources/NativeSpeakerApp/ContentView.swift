import NativeSpeakerCore
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @AppStorage(LayoutPreset.storageKey) private var layoutPresetRawValue = LayoutPreset.balanced.rawValue
    @State private var showingTextImport = false
    @State private var showingSettings = false
    @State private var showingFileImporter = false

    var body: some View {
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
        .navigationTitle("Native Speaker Reader")
        .toolbar {
            if viewModel.isDemoMode {
                ToolbarItem {
                    Label("Demo", systemImage: "play.circle")
                        .foregroundStyle(.secondary)
                }
            }
            ToolbarItemGroup {
                Menu {
                    ForEach(LayoutPreset.allCases) { preset in
                        Button {
                            layoutPresetRawValue = preset.rawValue
                        } label: {
                            Label(preset.title, systemImage: layoutPreset == preset ? "checkmark" : preset.systemImage)
                        }
                    }
                } label: {
                    Label("Layout", systemImage: layoutPreset.systemImage)
                }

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

    private var layoutPreset: LayoutPreset {
        LayoutPreset(rawValue: layoutPresetRawValue) ?? .balanced
    }
}

private extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
}
