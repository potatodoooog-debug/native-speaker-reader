import NativeSpeakerCore
import SwiftUI

struct DiagnosticSuggestionList: View {
    let diagnostic: AIProviderDiagnostic

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Try this")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            ForEach(diagnostic.suggestions, id: \.self) { suggestion in
                Label(suggestion, systemImage: "checkmark.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
