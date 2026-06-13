import Foundation

public struct AIProviderSettingsStore {
    public static let defaultsKey = "NativeSpeakerReader.aiProviderConfiguration"
    public static let legacyDefaultsDomains = ["NativeSpeakerApp"]

    private let defaults: UserDefaults
    private let fileURL: URL
    private let legacyDefaults: [UserDefaults]

    public init(
        defaults: UserDefaults = .standard,
        fileURL: URL = Self.defaultConfigurationURL(),
        legacyDefaults: [UserDefaults] = Self.legacyDefaultsDomains.compactMap(UserDefaults.init(suiteName:))
    ) {
        self.defaults = defaults
        self.fileURL = fileURL
        self.legacyDefaults = legacyDefaults
    }

    public var configurationFileURL: URL {
        fileURL
    }

    public func load() -> AIProviderConfiguration {
        if let configuration = loadFromFile() {
            return configuration
        }

        if let configuration = loadFromDefaults() {
            save(configuration)
            return configuration
        }

        if let configuration = loadFromLegacyDefaults() {
            save(configuration)
            return configuration
        }

        return .defaultOpenAI
    }

    public func save(_ configuration: AIProviderConfiguration) {
        let normalized = configuration.normalized
        guard let data = try? JSONEncoder().encode(normalized) else {
            return
        }

        defaults.set(data, forKey: Self.defaultsKey)

        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // The app can still continue from UserDefaults if the shared file write fails.
        }
    }

    public static func defaultConfigurationURL() -> URL {
        FileStore.applicationSupportStore()
            .rootDirectory
            .appending(path: "AIProviderConfiguration.json")
    }

    private func loadFromFile() -> AIProviderConfiguration? {
        guard let data = try? Data(contentsOf: fileURL),
              let configuration = try? JSONDecoder().decode(AIProviderConfiguration.self, from: data) else {
            return nil
        }
        return configuration.normalized
    }

    private func loadFromDefaults() -> AIProviderConfiguration? {
        guard let data = defaults.data(forKey: Self.defaultsKey),
              let configuration = try? JSONDecoder().decode(AIProviderConfiguration.self, from: data) else {
            return nil
        }
        return configuration.normalized
    }

    private func loadFromLegacyDefaults() -> AIProviderConfiguration? {
        for defaults in legacyDefaults {
            guard let configuration = Self.loadConfiguration(from: defaults) else {
                continue
            }
            return configuration
        }
        return nil
    }

    private static func loadConfiguration(from defaults: UserDefaults) -> AIProviderConfiguration? {
        guard let data = defaults.data(forKey: defaultsKey),
              let configuration = try? JSONDecoder().decode(AIProviderConfiguration.self, from: data) else {
            return nil
        }
        return configuration.normalized
    }
}
