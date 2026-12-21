import SwiftUI

struct RootView: View {
    @State private var viewModel: ReaderViewModel?

    var body: some View {
        Group {
            if let viewModel {
                ContentView(viewModel: viewModel)
            } else {
                ProgressView("Preparing reader...")
                    .task {
                        viewModel = DemoHarness.makeViewModel()
                }
            }
        }
        .frame(minWidth: 720, minHeight: 640)
        #if os(macOS)
        .background(
            WindowStateRestorer(
                autosaveName: "NativeSpeakerReader.mainWindow",
                minimumSize: .init(width: 720, height: 640)
            )
            .frame(width: 0, height: 0)
        )
        #endif
    }
}
