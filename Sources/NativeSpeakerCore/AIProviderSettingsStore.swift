import Foundation

public struct AIProviderSettingsStore {
    private let defaults: UserDefaults
    private let key = "NativeSpeakerReader.aiProviderConfiguration"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> AIProviderConfiguration {
        guard let data = defaults.data(forKey: key),
              let configuration = try? JSONDecoder().decode(AIProviderConfiguration.self, from: data) else {
            return .defaultOpenAI
        }
        return configuration.normalized
    }

    public func save(_ configuration: AIProviderConfiguration) {
        guard let data = try? JSONEncoder().encode(configuration.normalized) else {
            return
        }
        defaults.set(data, forKey: key)
    }
}
