import Foundation
import NativeSpeakerCore

@main
struct NativeSpeakerAIValidation {
    static func main() async throws {
        let request = LookupRequest(
            selectedText: "It only needs to make the next sentence easier.",
            surroundingContext: """
            Good small talk does not need to be impressive. It only needs to make the next sentence easier.
            """,
            documentKind: .text
        )

        guard let apiKey = try readAPIKey() else {
            print("No OpenAI API key found in OPENAI_API_KEY or Keychain. Live validation skipped.")
            print("Set an API key in the app Settings or export OPENAI_API_KEY to run the live check.")
            return
        }

        let model = ProcessInfo.processInfo.environment["OPENAI_MODEL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let client = OpenAIResponsesClient(model: model?.isEmpty == false ? model! : "gpt-4.1-mini")

        print("API key detected. Running live OpenAI Responses validation.")
        let result = try await client.explain(request, apiKey: apiKey)

        try check(!result.chineseExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Chinese explanation was empty.")
        try check(!result.grammarAnalysis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Grammar analysis was empty.")

        print("Live validation passed.")
        print("Returned fields: chineseExplanation, grammarAnalysis, usageScenarios, keyPhrases, naturalExpressionNotes.")
    }

    private static func readAPIKey() throws -> String? {
        if let value = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !value.isEmpty {
            return value
        }

        return try KeychainStore().read(account: NativeSpeakerKeychainAccount.openAIAPIKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nilIfEmpty
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw ValidationFailure(message)
        }
    }
}

private struct ValidationFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
