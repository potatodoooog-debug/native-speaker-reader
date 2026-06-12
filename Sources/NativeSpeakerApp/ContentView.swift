import NativeSpeakerCore
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @State private var showingTextImport = false
    @State private var showingSettings = false
    @State private var showingFileImporter = false

    var body: some View {
        NavigationSplitView {
            LibrarySidebar(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 170, ideal: 210, max: 260)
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
            .navigationSplitViewColumnWidth(min: 520, ideal: 760)
        } detail: {
            ExplanationPanel(viewModel: viewModel)
                .frame(minWidth: 340, idealWidth: 430, maxWidth: 520)
                .navigationSplitViewColumnWidth(min: 340, ideal: 430, max: 520)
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
}

private extension Notification.Name {
    static let explainSelectionShortcut = Notification.Name("NativeSpeakerExplainSelectionShortcut")
}
