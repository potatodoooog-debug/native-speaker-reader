import Foundation

public struct AIProviderSettingsStore {
    public static let defaultsKey = "NativeSpeakerReader.aiProviderConfiguration"
    public static let presetMemoryDefaultsKey = "NativeSpeakerReader.aiProviderPresetMemory"
    public static let selectedPresetDefaultsKey = "NativeSpeakerReader.aiProviderSelectedPresetID"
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
        if let snapshot = loadSnapshotFromFile() {
            return AIProviderPreset.healLegacyConfiguration(snapshot.configuration)
        }

        if let configuration = loadFromDefaults() {
            let healed = AIProviderPreset.healLegacyConfiguration(configuration)
            save(healed)
            return healed
        }

        if let configuration = loadFromLegacyDefaults() {
            let healed = AIProviderPreset.healLegacyConfiguration(configuration)
            save(healed)
            return healed
        }

        return .defaultOpenAI
    }

    public func save(_ configuration: AIProviderConfiguration) {
        let memory = loadPresetMemory()
        save(configuration, presetMemory: memory)
    }

    public func loadPresetMemory() -> AIProviderPresetMemory {
        if let snapshot = loadSnapshotFromFile() {
            return snapshot.presetMemory.healed
        }

        if let data = defaults.data(forKey: Self.presetMemoryDefaultsKey),
           let memory = try? JSONDecoder().decode(AIProviderPresetMemory.self, from: data) {
            return memory.healed
        }

        return AIProviderPresetMemory()
    }

    public func loadSelectedPresetID(matching configuration: AIProviderConfiguration) -> String {
        if let snapshot = loadSnapshotFromFile(),
           let selectedPresetID = Self.validPresetID(snapshot.selectedPresetID) {
            return selectedPresetID
        }

        if let selectedPresetID = Self.validPresetID(defaults.string(forKey: Self.selectedPresetDefaultsKey)) {
            return selectedPresetID
        }

        return AIProviderPreset.matchingPreset(for: configuration).id
    }

    public func save(_ configuration: AIProviderConfiguration, presetMemory: AIProviderPresetMemory) {
        save(
            configuration,
            presetMemory: presetMemory,
            selectedPresetID: AIProviderPreset.matchingPreset(for: configuration).id
        )
    }

    public func save(
        _ configuration: AIProviderConfiguration,
        presetMemory: AIProviderPresetMemory,
        selectedPresetID: String
    ) {
        let normalized = configuration.normalized
        let normalizedMemory = presetMemory.normalized
        let normalizedPresetID = Self.validPresetID(selectedPresetID)
            ?? AIProviderPreset.matchingPreset(for: normalized).id
        guard let configurationData = try? JSONEncoder().encode(normalized),
              let memoryData = try? JSONEncoder().encode(normalizedMemory),
              let snapshotData = try? JSONEncoder().encode(Snapshot(
                configuration: normalized,
                presetMemory: normalizedMemory,
                selectedPresetID: normalizedPresetID
              )) else {
            return
        }

        defaults.set(configurationData, forKey: Self.defaultsKey)
        defaults.set(memoryData, forKey: Self.presetMemoryDefaultsKey)
        defaults.set(normalizedPresetID, forKey: Self.selectedPresetDefaultsKey)

        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try snapshotData.write(to: fileURL, options: [.atomic])
        } catch {
            // The app can still continue from UserDefaults if the shared file write fails.
        }
    }

    public static func defaultConfigurationURL() -> URL {
        FileStore.applicationSupportStore()
            .rootDirectory
            .appending(path: "AIProviderConfiguration.json")
    }

    private func loadSnapshotFromFile() -> Snapshot? {
        guard let data = try? Data(contentsOf: fileURL) else {
            return nil
        }

        if let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) {
            return snapshot.normalized
        }

        if let configuration = try? JSONDecoder().decode(AIProviderConfiguration.self, from: data) {
            return Snapshot(configuration: configuration.normalized, presetMemory: AIProviderPresetMemory())
        }

        return nil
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

    private static func validPresetID(_ presetID: String?) -> String? {
        guard let presetID,
              AIProviderPreset.preset(id: presetID) != nil else {
            return nil
        }
        return presetID
    }

    private struct Snapshot: Codable {
        var configuration: AIProviderConfiguration
        var presetMemory: AIProviderPresetMemory
        var selectedPresetID: String?

        var normalized: Snapshot {
            Snapshot(
                configuration: AIProviderPreset.healLegacyConfiguration(configuration),
                presetMemory: presetMemory.healed,
                selectedPresetID: Self.validPresetID(selectedPresetID)
            )
        }

        private static func validPresetID(_ presetID: String?) -> String? {
            AIProviderSettingsStore.validPresetID(presetID)
        }
    }
}

private extension AIProviderPresetMemory {
    var normalized: AIProviderPresetMemory {
        AIProviderPresetMemory(
            configurationsByPresetID: configurationsByPresetID.mapValues { $0.normalized }
        )
    }

    var healed: AIProviderPresetMemory {
        AIProviderPresetMemory(
            configurationsByPresetID: configurationsByPresetID.mapValues {
                AIProviderPreset.healLegacyConfiguration($0)
            }
        )
    }
}
