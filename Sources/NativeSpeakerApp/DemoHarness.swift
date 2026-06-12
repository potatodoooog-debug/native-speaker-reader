import Foundation
import NativeSpeakerCore

@MainActor
enum DemoHarness {
    static var isEnabled: Bool {
        ProcessInfo.processInfo.environment["NSR_DEMO"] == "1"
            || ProcessInfo.processInfo.arguments.contains("--demo")
    }

    static func makeViewModel() -> ReaderViewModel {
        let fileStore = isEnabled ? demoFileStore() : .applicationSupportStore()
        let repository = LocalReadingRepository(fileStore: fileStore)

        if isEnabled {
            _ = seedDemoContentIfNeeded(in: repository)
        }

        return ReaderViewModel(
            repository: repository,
            aiClient: isEnabled ? PreviewAIClient() : OpenAIResponsesClient(),
            fileStore: fileStore,
            isDemoMode: isEnabled
        )
    }

    private static func demoFileStore() -> FileStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return FileStore(rootDirectory: base.appending(path: "NativeSpeakerReaderDemo", directoryHint: .isDirectory))
    }

    @discardableResult
    static func seedDemoContentIfNeeded(in repository: LocalReadingRepository) -> ReadingDocument? {
        if let existing = repository.documents.first(where: { $0.title == demoTitle }) {
            return existing
        }

        do {
            return try repository.addTextDocument(
                title: demoTitle,
                text: demoArticle
            )
        } catch {
            // Demo seeding should never block the app from launching.
            return nil
        }
    }

    static func isDemoDocument(_ document: ReadingDocument?) -> Bool {
        document?.title == demoTitle
    }

    static let demoTitle = "Demo: Small Talk That Actually Works"

    private static let demoArticle = """
    Small talk is often misunderstood. It is not about saying something brilliant. It is about creating a small bridge between two people.

    Imagine you have just joined a new team. During a coffee break, someone says, "This weather makes it hard to focus." A literal answer might be, "Yes, the temperature is high." A more natural response would be, "I know, I keep wanting to take a walk instead of opening my laptop."

    The second answer works better because it gives the other person something to connect with. Native speakers often use small talk to test the mood of a conversation before moving into serious topics. The words are simple, but the social function is important.

    A useful pattern is to notice, agree lightly, and add a small personal detail. For example: "Yeah, Mondays always feel slower after a busy weekend." This is casual, safe, and easy for the other person to answer.

    Good small talk does not need to be impressive. It only needs to make the next sentence easier.
    """
}
