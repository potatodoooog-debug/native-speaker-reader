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
        .frame(minWidth: 980, minHeight: 640)
    }
}
