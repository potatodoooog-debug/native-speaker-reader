import NativeSpeakerCore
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
                        viewModel = ReaderViewModel(
                            repository: LocalReadingRepository()
                        )
                    }
            }
        }
    }
}
