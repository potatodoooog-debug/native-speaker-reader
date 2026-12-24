import Foundation

public enum AppUpdateConstants {
    public static let defaultGitHubOwner = "potatodoooog-debug"
    public static let defaultGitHubRepo = "native-speaker-reader"
    public static let defaultReleasesPageURL = URL(string: "https://github.com/potatodoooog-debug/native-speaker-reader/releases")!
    public static let defaultLatestReleaseAPIURL = URL(string: "https://api.github.com/repos/potatodoooog-debug/native-speaker-reader/releases/latest")!
}

public struct SemanticVersion: Comparable, Equatable, Codable, Sendable {
    public let major: Int
    public let minor: Int
    public let patch: Int
    public let prerelease: String?

    public init?(_ raw: String) {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }

        if trimmed.hasPrefix("v") || trimmed.hasPrefix("V") {
            trimmed.removeFirst()
        }

        if let plusIndex = trimmed.firstIndex(of: "+") {
            trimmed = String(trimmed[..<plusIndex])
        }

        let coreString: String
        let prereleaseValue: String?
        if let dashIndex = trimmed.firstIndex(of: "-") {
            coreString = String(trimmed[..<dashIndex])
            let suffix = String(trimmed[trimmed.index(after: dashIndex)...])
            guard !suffix.isEmpty else {
                return nil
            }
            prereleaseValue = suffix
        } else {
            coreString = trimmed
            prereleaseValue = nil
        }

        let parts = coreString.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2 || parts.count == 3 else {
            return nil
        }

        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty,
                  part.allSatisfy(\.isASCII),
                  part.allSatisfy({ $0 >= "0" && $0 <= "9" }),
                  let value = Int(part) else {
                return nil
            }
            numbers.append(value)
        }

        self.major = numbers[0]
        self.minor = numbers[1]
        self.patch = numbers.count == 3 ? numbers[2] : 0
        self.prerelease = prereleaseValue
    }

    public var displayString: String {
        if let prerelease {
            return "\(major).\(minor).\(patch)-\(prerelease)"
        }
        return "\(major).\(minor).\(patch)"
    }

    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major {
            return lhs.major < rhs.major
        }
        if lhs.minor != rhs.minor {
            return lhs.minor < rhs.minor
        }
        if lhs.patch != rhs.patch {
            return lhs.patch < rhs.patch
        }
        switch (lhs.prerelease, rhs.prerelease) {
        case (nil, nil):
            return false
        case (nil, .some):
            return false
        case (.some, nil):
            return true
        case (.some(let left), .some(let right)):
            return left.localizedStandardCompare(right) == .orderedAscending
        }
    }
}

public enum AppUpdateInstallationMode: Equatable, Sendable {
    case localGitRepository(repoRoot: URL, appBundleURL: URL)
    case standaloneRelease

    public var displayTitle: String {
        switch self {
        case .localGitRepository:
            "Local Git build"
        case .standaloneRelease:
            "Standalone app"
        }
    }
}

public enum AppUpdateEnvironment {
    public static func detect(
        bundleURL: URL = Bundle.main.bundleURL,
        fileManager: FileManager = .default
    ) -> AppUpdateInstallationMode {
        let resolved = bundleURL.resolvingSymlinksInPath().standardizedFileURL
        guard resolved.pathExtension == "app" else {
            return .standaloneRelease
        }

        let parentDir = resolved.deletingLastPathComponent()
        guard parentDir.lastPathComponent == "dist" else {
            return .standaloneRelease
        }

        let repoRoot = parentDir.deletingLastPathComponent()
        let gitPath = repoRoot.appending(path: ".git").path
        let packageScriptPath = repoRoot.appending(path: "Scripts/package-macos-app.sh").path
        guard fileManager.fileExists(atPath: gitPath),
              fileManager.fileExists(atPath: packageScriptPath) else {
            return .standaloneRelease
        }

        return .localGitRepository(repoRoot: repoRoot, appBundleURL: resolved)
    }
}

public struct CommandExecutionOutput: Equatable, Sendable {
    public var exitCode: Int32
    public var stdout: String
    public var stderr: String

    public init(exitCode: Int32, stdout: String, stderr: String = "") {
        self.exitCode = exitCode
        self.stdout = stdout
        self.stderr = stderr
    }
}

public protocol CommandRunning: Sendable {
    func run(
        executablePath: String,
        arguments: [String],
        workingDirectory: URL?,
        environment: [String: String],
        timeoutSeconds: TimeInterval
    ) async throws -> CommandExecutionOutput
}

public struct ProcessCommandRunner: CommandRunning, Sendable {
    private static let defaultSearchPaths = [
        "/opt/homebrew/bin",
        "/usr/local/bin",
        "/usr/bin",
        "/bin",
        "/usr/sbin",
        "/sbin"
    ]

    public init() {}

    public static func resolveExecutable(
        named name: String,
        extraCandidates: [String] = [],
        fileManager: FileManager = .default,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> String? {
        var candidates = extraCandidates
        for directory in ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"] {
            candidates.append("\(directory)/\(name)")
        }
        if let pathValue = environment["PATH"] {
            for directory in pathValue.split(separator: ":").map(String.init) where !directory.isEmpty {
                candidates.append("\(directory)/\(name)")
            }
        }

        var seen: Set<String> = []
        for candidate in candidates where seen.insert(candidate).inserted {
            if fileManager.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }

    public func run(
        executablePath: String,
        arguments: [String],
        workingDirectory: URL?,
        environment: [String: String],
        timeoutSeconds: TimeInterval
    ) async throws -> CommandExecutionOutput {
        let mergedEnvironment = Self.mergedEnvironment(over: environment)
        let commandLabel = ([executablePath] + arguments).joined(separator: " ")

        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = arguments
            process.currentDirectoryURL = workingDirectory
            process.environment = mergedEnvironment

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe
            process.standardInput = FileHandle.nullDevice

            let state = ProcessCompletionState()
            let drainGroup = DispatchGroup()

            let stdoutQueue = DispatchQueue(label: "com.elriclee.NativeSpeakerReader.ProcessStdout", qos: .utility)
            let stderrQueue = DispatchQueue(label: "com.elriclee.NativeSpeakerReader.ProcessStderr", qos: .utility)

            drainGroup.enter()
            stdoutQueue.async {
                let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                state.setStdout(data)
                drainGroup.leave()
            }

            drainGroup.enter()
            stderrQueue.async {
                let data = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                state.setStderr(data)
                drainGroup.leave()
            }

            let timeoutWorkItem = DispatchWorkItem {
                if state.markTimedOut(), process.isRunning {
                    process.terminate()
                }
            }
            state.setTimeoutWorkItem(timeoutWorkItem)
            DispatchQueue.global(qos: .utility).asyncAfter(
                deadline: .now() + max(1, timeoutSeconds),
                execute: timeoutWorkItem
            )

            process.terminationHandler = { finishedProcess in
                state.cancelTimeout()
                drainGroup.notify(queue: DispatchQueue.global(qos: .utility)) {
                    guard state.tryComplete() else {
                        return
                    }
                    if state.timedOut {
                        continuation.resume(throwing: AppUpdateError.commandTimedOut(command: commandLabel))
                        return
                    }
                    let output = state.makeOutput(exitCode: finishedProcess.terminationStatus)
                    continuation.resume(returning: output)
                }
            }

            do {
                try process.run()
            } catch {
                state.cancelTimeout()
                try? stdoutPipe.fileHandleForReading.close()
                try? stderrPipe.fileHandleForReading.close()
                if state.tryComplete() {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private static func mergedEnvironment(over overrides: [String: String]) -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        for (key, value) in overrides {
            env[key] = value
        }

        let existingPath = env["PATH"] ?? ""
        var pathEntries = existingPath.split(separator: ":").map(String.init).filter { !$0.isEmpty }
        for fallback in defaultSearchPaths where !pathEntries.contains(fallback) {
            pathEntries.append(fallback)
        }
        env["PATH"] = pathEntries.joined(separator: ":")
        env["GIT_TERMINAL_PROMPT"] = "0"
        env["GCM_INTERACTIVE"] = "never"
        return env
    }
}

private final class ProcessCompletionState: @unchecked Sendable {
    private let lock = NSLock()
    private var stdoutData = Data()
    private var stderrData = Data()
    private var completed = false
    private var timeoutWorkItem: DispatchWorkItem?
    private(set) var timedOut = false

    func setTimeoutWorkItem(_ item: DispatchWorkItem) {
        lock.withLock {
            timeoutWorkItem = item
        }
    }

    func cancelTimeout() {
        let item: DispatchWorkItem? = lock.withLock {
            let current = timeoutWorkItem
            timeoutWorkItem = nil
            return current
        }
        item?.cancel()
    }

    func setStdout(_ data: Data) {
        lock.withLock {
            stdoutData = data
        }
    }

    func setStderr(_ data: Data) {
        lock.withLock {
            stderrData = data
        }
    }

    func markTimedOut() -> Bool {
        lock.withLock {
            guard !completed else {
                return false
            }
            timedOut = true
            return true
        }
    }

    func tryComplete() -> Bool {
        lock.withLock {
            guard !completed else {
                return false
            }
            completed = true
            return true
        }
    }

    func makeOutput(exitCode: Int32) -> CommandExecutionOutput {
        lock.withLock {
            CommandExecutionOutput(
                exitCode: exitCode,
                stdout: String(decoding: stdoutData, as: UTF8.self),
                stderr: String(decoding: stderrData, as: UTF8.self)
            )
        }
    }
}

public struct AppUpdateCheckResult: Equatable, Sendable {
    public var mode: AppUpdateInstallationMode
    public var currentVersion: String
    public var latestVersion: String?
    public var hasUpdate: Bool
    public var behindCommitCount: Int
    public var isWorkingTreeDirty: Bool
    public var changeSummaries: [String]
    public var releasePageURL: URL
    public var checkedAt: Date

    public init(
        mode: AppUpdateInstallationMode,
        currentVersion: String,
        latestVersion: String?,
        hasUpdate: Bool,
        behindCommitCount: Int,
        isWorkingTreeDirty: Bool,
        changeSummaries: [String],
        releasePageURL: URL,
        checkedAt: Date
    ) {
        self.mode = mode
        self.currentVersion = currentVersion
        self.latestVersion = latestVersion
        self.hasUpdate = hasUpdate
        self.behindCommitCount = behindCommitCount
        self.isWorkingTreeDirty = isWorkingTreeDirty
        self.changeSummaries = changeSummaries
        self.releasePageURL = releasePageURL
        self.checkedAt = checkedAt
    }
}

public enum AppUpdateApplyResult: Equatable, Sendable {
    case alreadyUpToDate
    case readyToRelaunch(appBundleURL: URL)
}

public enum AppUpdateError: Error, LocalizedError, Equatable, Sendable {
    case gitNotFound
    case swiftNotFound
    case dirtyWorkingTree
    case commandFailed(command: String, exitCode: Int32, stderr: String)
    case commandTimedOut(command: String)
    case networkFailed(String)
    case invalidResponse
    case notLocalGitInstallation

    public var errorDescription: String? {
        switch self {
        case .gitNotFound:
            return "Git was not found on this Mac. Install Xcode Command Line Tools or Homebrew Git to update from the local repository."
        case .swiftNotFound:
            return "Swift toolchain was not found on this Mac. Install Xcode Command Line Tools to build updates locally."
        case .dirtyWorkingTree:
            return "Uncommitted local changes are present in this repository. Commit, stash, or discard tracked changes before updating."
        case .commandFailed(let command, let exitCode, let stderr):
            let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            if detail.isEmpty {
                return "Update step failed (\(command), exit code \(exitCode))."
            }
            let tail = detail.split(whereSeparator: \.isNewline).suffix(4).joined(separator: "\n")
            return "Update step failed (\(command), exit code \(exitCode)):\n\(tail)"
        case .commandTimedOut(let command):
            return "Update step timed out: \(command)."
        case .networkFailed(let message):
            return "Could not check GitHub Releases: \(message)"
        case .invalidResponse:
            return "Received an unexpected response from GitHub Releases."
        case .notLocalGitInstallation:
            return "Automatic local rebuild is only available when MurMur Reader is launched from a local Git checkout."
        }
    }
}

public struct LocalGitUpdater: Sendable {
    private let runner: any CommandRunning
    private let gitExecutablePath: String?
    private let swiftExecutablePath: String?

    public init(
        runner: any CommandRunning = ProcessCommandRunner(),
        gitExecutablePath: String? = nil,
        swiftExecutablePath: String? = nil
    ) {
        self.runner = runner
        self.gitExecutablePath = gitExecutablePath
        self.swiftExecutablePath = swiftExecutablePath
    }

    public func checkForUpdate(
        repoRoot: URL,
        appBundleURL: URL,
        currentVersion: String
    ) async throws -> AppUpdateCheckResult {
        let git = try resolveGit()

        let statusOutput = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "status", "--porcelain", "--untracked-files=no"],
            workingDirectory: nil,
            timeoutSeconds: 10
        )
        let isDirty = !statusOutput.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        _ = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "fetch", "origin", "main", "--quiet"],
            workingDirectory: nil,
            timeoutSeconds: 25
        )

        let revListOutput = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "rev-list", "--left-right", "--count", "HEAD...origin/main"],
            workingDirectory: nil,
            timeoutSeconds: 10
        )
        let behindCount = Self.parseBehindCount(revListOutput.stdout)

        var changeSummaries: [String] = []
        var latestVersion: String? = behindCount == 0 ? currentVersion : nil

        if behindCount > 0 {
            let logOutput = try await runChecked(
                executablePath: git,
                arguments: ["-C", repoRoot.path, "log", "--format=%s", "-n", "5", "HEAD..origin/main"],
                workingDirectory: nil,
                timeoutSeconds: 10
            )
            changeSummaries = logOutput.stdout
                .split(whereSeparator: \.isNewline)
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            let showOutput = try? await runner.run(
                executablePath: git,
                arguments: ["-C", repoRoot.path, "show", "origin/main:Scripts/package-macos-app.sh"],
                workingDirectory: nil,
                environment: [:],
                timeoutSeconds: 10
            )
            if let showOutput, showOutput.exitCode == 0,
               let parsedVersion = Self.extractVersion(fromPackageScript: showOutput.stdout) {
                latestVersion = parsedVersion
            } else {
                latestVersion = currentVersion
            }
        }

        return AppUpdateCheckResult(
            mode: .localGitRepository(repoRoot: repoRoot, appBundleURL: appBundleURL),
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            hasUpdate: behindCount > 0,
            behindCommitCount: behindCount,
            isWorkingTreeDirty: isDirty,
            changeSummaries: Array(changeSummaries.prefix(5)),
            releasePageURL: AppUpdateConstants.defaultReleasesPageURL,
            checkedAt: Date()
        )
    }

    public func applyUpdate(
        repoRoot: URL,
        appBundleURL: URL,
        refreshDesktopAlias: Bool = false,
        onProgress: @Sendable (String) -> Void = { _ in }
    ) async throws -> AppUpdateApplyResult {
        let git = try resolveGit()
        let swift = try resolveSwift()

        let statusOutput = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "status", "--porcelain", "--untracked-files=no"],
            workingDirectory: nil,
            timeoutSeconds: 10
        )
        if !statusOutput.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw AppUpdateError.dirtyWorkingTree
        }

        onProgress("Fetching latest updates...")
        _ = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "fetch", "origin", "main", "--quiet"],
            workingDirectory: nil,
            timeoutSeconds: 25
        )

        let headOutput = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "rev-parse", "HEAD"],
            workingDirectory: nil,
            timeoutSeconds: 10
        )
        let originOutput = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "rev-parse", "origin/main"],
            workingDirectory: nil,
            timeoutSeconds: 10
        )

        let headSHA = headOutput.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let originSHA = originOutput.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        if !headSHA.isEmpty, headSHA == originSHA {
            return .alreadyUpToDate
        }

        onProgress("Pulling latest code...")
        _ = try await runChecked(
            executablePath: git,
            arguments: ["-C", repoRoot.path, "pull", "--ff-only", "origin", "main"],
            workingDirectory: nil,
            timeoutSeconds: 45
        )

        onProgress("Building new version...")
        _ = try await runChecked(
            executablePath: swift,
            arguments: ["build", "-c", "release", "--product", "NativeSpeakerApp"],
            workingDirectory: repoRoot,
            timeoutSeconds: 180
        )

        onProgress("Packaging MurMur Reader.app...")
        let packageEnv = refreshDesktopAlias ? ["NSR_CREATE_DESKTOP_ALIAS": "1"] : [:]
        _ = try await runChecked(
            executablePath: "/bin/bash",
            arguments: ["Scripts/package-macos-app.sh"],
            workingDirectory: repoRoot,
            environment: packageEnv,
            timeoutSeconds: 90
        )

        return .readyToRelaunch(appBundleURL: appBundleURL)
    }

    public static func localUpdateCommand(repoRoot: URL) -> String {
        let escaped = repoRoot.path.replacingOccurrences(of: "'", with: "'\\''")
        return "cd '\(escaped)' && Scripts/update-local.sh"
    }

    private func resolveGit() throws -> String {
        if let gitExecutablePath {
            return gitExecutablePath
        }
        guard let resolved = ProcessCommandRunner.resolveExecutable(named: "git") else {
            throw AppUpdateError.gitNotFound
        }
        return resolved
    }

    private func resolveSwift() throws -> String {
        if let swiftExecutablePath {
            return swiftExecutablePath
        }
        guard let resolved = ProcessCommandRunner.resolveExecutable(named: "swift") else {
            throw AppUpdateError.swiftNotFound
        }
        return resolved
    }

    @discardableResult
    private func runChecked(
        executablePath: String,
        arguments: [String],
        workingDirectory: URL?,
        environment: [String: String] = [:],
        timeoutSeconds: TimeInterval
    ) async throws -> CommandExecutionOutput {
        let output = try await runner.run(
            executablePath: executablePath,
            arguments: arguments,
            workingDirectory: workingDirectory,
            environment: environment,
            timeoutSeconds: timeoutSeconds
        )
        if output.exitCode != 0 {
            let label = ([URL(fileURLWithPath: executablePath).lastPathComponent] + arguments).joined(separator: " ")
            throw AppUpdateError.commandFailed(command: label, exitCode: output.exitCode, stderr: output.stderr)
        }
        return output
    }

    private static func parseBehindCount(_ stdout: String) -> Int {
        let tokens = stdout
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: \.isWhitespace)
        guard tokens.count >= 2, let behind = Int(tokens[1]) else {
            return 0
        }
        return max(0, behind)
    }

    private static func extractVersion(fromPackageScript script: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: #"(?m)^VERSION="([^"]+)""#) else {
            return nil
        }
        let range = NSRange(script.startIndex..<script.endIndex, in: script)
        guard let match = regex.firstMatch(in: script, range: range),
              let versionRange = Range(match.range(at: 1), in: script) else {
            return nil
        }
        return String(script[versionRange])
    }
}

public struct GitHubReleaseUpdater: Sendable {
    private struct ReleasePayload: Decodable {
        var tagName: String
        var name: String?
        var body: String?
        var htmlURL: String?

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case name
            case body
            case htmlURL = "html_url"
        }
    }

    private let session: URLSession
    private let apiURL: URL
    private let releasesPageURL: URL

    public init(
        session: URLSession = .shared,
        apiURL: URL = AppUpdateConstants.defaultLatestReleaseAPIURL,
        releasesPageURL: URL = AppUpdateConstants.defaultReleasesPageURL
    ) {
        self.session = session
        self.apiURL = apiURL
        self.releasesPageURL = releasesPageURL
    }

    public func checkForUpdate(currentVersion: String) async throws -> AppUpdateCheckResult {
        var request = URLRequest(url: apiURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("MurMurReader/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw AppUpdateError.networkFailed(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppUpdateError.invalidResponse
        }

        if httpResponse.statusCode == 404 {
            return AppUpdateCheckResult(
                mode: .standaloneRelease,
                currentVersion: currentVersion,
                latestVersion: nil,
                hasUpdate: false,
                behindCommitCount: 0,
                isWorkingTreeDirty: false,
                changeSummaries: [],
                releasePageURL: releasesPageURL,
                checkedAt: Date()
            )
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw AppUpdateError.networkFailed("GitHub returned HTTP \(httpResponse.statusCode).")
        }

        let payload: ReleasePayload
        do {
            payload = try JSONDecoder().decode(ReleasePayload.self, from: data)
        } catch {
            throw AppUpdateError.invalidResponse
        }

        let remoteSemver = SemanticVersion(payload.tagName)
        let currentSemver = SemanticVersion(currentVersion)
        let latestVersion = remoteSemver?.displayString ?? payload.tagName
        let hasUpdate: Bool
        if let remoteSemver, let currentSemver {
            hasUpdate = remoteSemver > currentSemver
        } else {
            hasUpdate = false
        }

        let releaseURL = payload.htmlURL.flatMap(URL.init(string:)) ?? releasesPageURL
        let summaries = Self.parseSummaryLines(from: payload.body)

        return AppUpdateCheckResult(
            mode: .standaloneRelease,
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            hasUpdate: hasUpdate,
            behindCommitCount: 0,
            isWorkingTreeDirty: false,
            changeSummaries: summaries,
            releasePageURL: releaseURL,
            checkedAt: Date()
        )
    }

    private static func parseSummaryLines(from body: String?) -> [String] {
        guard let body else {
            return []
        }

        return body
            .split(whereSeparator: \.isNewline)
            .map { line in
                var trimmed = String(line).trimmingCharacters(in: .whitespacesAndNewlines)
                while trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("#") {
                    if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                        trimmed.removeFirst(2)
                    } else if trimmed.hasPrefix("#") {
                        trimmed.removeFirst()
                    }
                    trimmed = trimmed.trimmingCharacters(in: .whitespaces)
                }
                return trimmed
            }
            .filter { !$0.isEmpty }
            .prefix(5)
            .map { $0 }
    }
}

public struct UpdatePreferencesStore: Sendable {
    private final class DefaultsBox: @unchecked Sendable {
        let defaults: UserDefaults

        init(defaults: UserDefaults) {
            self.defaults = defaults
        }
    }

    private let box: DefaultsBox

    public init(defaults: UserDefaults = .standard) {
        self.box = DefaultsBox(defaults: defaults)
    }

    public var automaticallyChecksForUpdates: Bool {
        get {
            if box.defaults.object(forKey: Self.automaticallyChecksForUpdatesKey) == nil {
                return true
            }
            return box.defaults.bool(forKey: Self.automaticallyChecksForUpdatesKey)
        }
        nonmutating set {
            box.defaults.set(newValue, forKey: Self.automaticallyChecksForUpdatesKey)
        }
    }

    public func lastAutomaticCheckDate() -> Date? {
        let timestamp = box.defaults.double(forKey: Self.lastAutomaticUpdateCheckAtKey)
        guard timestamp > 0 else {
            return nil
        }
        return Date(timeIntervalSince1970: timestamp)
    }

    public func recordAutomaticCheck(at date: Date = Date()) {
        box.defaults.set(date.timeIntervalSince1970, forKey: Self.lastAutomaticUpdateCheckAtKey)
    }

    public func shouldRunAutomaticCheck(
        now: Date = Date(),
        cooldownSeconds: TimeInterval = 86_400
    ) -> Bool {
        guard automaticallyChecksForUpdates else {
            return false
        }
        guard let lastDate = lastAutomaticCheckDate() else {
            return true
        }
        return now.timeIntervalSince(lastDate) >= cooldownSeconds
    }

    private static let automaticallyChecksForUpdatesKey = "NativeSpeakerReader.automaticallyChecksForUpdates"
    private static let lastAutomaticUpdateCheckAtKey = "NativeSpeakerReader.lastAutomaticUpdateCheckAt"
}

public struct AppUpdateService: Sendable {
    private let bundleURL: URL
    private let localUpdater: LocalGitUpdater
    private let releaseUpdater: GitHubReleaseUpdater
    public let preferencesStore: UpdatePreferencesStore

    public init(
        bundleURL: URL = Bundle.main.bundleURL,
        localUpdater: LocalGitUpdater = LocalGitUpdater(),
        releaseUpdater: GitHubReleaseUpdater = GitHubReleaseUpdater(),
        preferencesStore: UpdatePreferencesStore = UpdatePreferencesStore()
    ) {
        self.bundleURL = bundleURL
        self.localUpdater = localUpdater
        self.releaseUpdater = releaseUpdater
        self.preferencesStore = preferencesStore
    }

    public func detectInstallationMode() -> AppUpdateInstallationMode {
        AppUpdateEnvironment.detect(bundleURL: bundleURL)
    }

    public func checkForUpdate(currentVersion: String) async throws -> AppUpdateCheckResult {
        switch detectInstallationMode() {
        case .localGitRepository(let repoRoot, let appBundleURL):
            return try await localUpdater.checkForUpdate(
                repoRoot: repoRoot,
                appBundleURL: appBundleURL,
                currentVersion: currentVersion
            )
        case .standaloneRelease:
            return try await releaseUpdater.checkForUpdate(currentVersion: currentVersion)
        }
    }

    public func applyLocalUpdate(
        refreshDesktopAlias: Bool = false,
        onProgress: @Sendable (String) -> Void = { _ in }
    ) async throws -> AppUpdateApplyResult {
        guard case .localGitRepository(let repoRoot, let appBundleURL) = detectInstallationMode() else {
            throw AppUpdateError.notLocalGitInstallation
        }
        return try await localUpdater.applyUpdate(
            repoRoot: repoRoot,
            appBundleURL: appBundleURL,
            refreshDesktopAlias: refreshDesktopAlias,
            onProgress: onProgress
        )
    }
}

public enum LocalCodeSigningStatus: Equatable, Sendable {
    case appleDeveloper(identitySummary: String)
    case localPersistentSigner(identitySummary: String)
    case adhoc

    public var isPersistentlySigned: Bool {
        switch self {
        case .appleDeveloper, .localPersistentSigner:
            true
        case .adhoc:
            false
        }
    }

    public var settingsDisplayText: String {
        switch self {
        case .appleDeveloper:
            "已开启（Apple 开发者证书，更新免钥匙串弹窗）"
        case .localPersistentSigner:
            "已开启（本机固定签名，更新版本免钥匙串弹窗）"
        case .adhoc:
            "未开启（临时签名，更新重编后可能询问钥匙串密码）"
        }
    }
}

public struct LocalCodeSigningService: Sendable {
    public static let localSignerCommonName = "MurMur Reader Local Signer"
    private let runner: any CommandRunning

    public init(runner: any CommandRunning = ProcessCommandRunner()) {
        self.runner = runner
    }

    public static func parsePreferredIdentity(
        fromFindIdentityOutput output: String
    ) -> (sha1: String, name: String, isAppleDeveloper: Bool)? {
        guard let regex = try? NSRegularExpression(
            pattern: #"^\s*\d+\)\s+([0-9A-Fa-f]{40})\s+"([^"]+)""#,
            options: [.anchorsMatchLines]
        ) else {
            return nil
        }

        let nsRange = NSRange(output.startIndex..<output.endIndex, in: output)
        let matches = regex.matches(in: output, range: nsRange)

        var bestDevID: (String, String, Bool)?
        var bestAppleDev: (String, String, Bool)?
        var bestLocalSigner: (String, String, Bool)?

        for match in matches {
            guard let shaRange = Range(match.range(at: 1), in: output),
                  let nameRange = Range(match.range(at: 2), in: output) else {
                continue
            }
            let sha1 = String(output[shaRange]).uppercased()
            let name = String(output[nameRange])

            if name.contains("Developer ID Application:"), bestDevID == nil {
                bestDevID = (sha1, name, true)
            } else if name.contains("Apple Development:"), bestAppleDev == nil {
                bestAppleDev = (sha1, name, true)
            } else if name.contains(localSignerCommonName), bestLocalSigner == nil {
                bestLocalSigner = (sha1, name, false)
            }
        }

        return bestDevID ?? bestAppleDev ?? bestLocalSigner
    }

    public static func parseBundleStatus(
        infoPlistSigningMode: String?,
        codesignDetailsOutput: String
    ) -> LocalCodeSigningStatus {
        let authorityLines = codesignDetailsOutput
            .split(whereSeparator: \.isNewline)
            .compactMap { line -> String? in
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard trimmed.hasPrefix("Authority=") else {
                    return nil
                }
                return String(trimmed.dropFirst("Authority=".count))
            }

        if let devAuthority = authorityLines.first(where: {
            $0.contains("Developer ID Application:") || $0.contains("Apple Development:")
        }) {
            return .appleDeveloper(identitySummary: devAuthority)
        }
        if let localAuthority = authorityLines.first(where: { $0.contains(localSignerCommonName) }) {
            return .localPersistentSigner(identitySummary: localAuthority)
        }
        if codesignDetailsOutput.contains("Signature=adhoc") {
            return .adhoc
        }

        switch infoPlistSigningMode {
        case "apple-developer":
            return .appleDeveloper(identitySummary: "Apple Developer")
        case "local-signer":
            return .localPersistentSigner(identitySummary: localSignerCommonName)
        default:
            return .adhoc
        }
    }

    public func detectCurrentBundleStatus(bundle: Bundle = .main) async -> LocalCodeSigningStatus {
        let mode = bundle.object(forInfoDictionaryKey: "NSRCodeSigningMode") as? String
        let bundleURL = bundle.bundleURL
        guard bundleURL.pathExtension == "app" else {
            return Self.parseBundleStatus(infoPlistSigningMode: mode, codesignDetailsOutput: "")
        }

        let output = try? await runner.run(
            executablePath: "/usr/bin/codesign",
            arguments: ["-dvvv", bundleURL.path],
            workingDirectory: nil,
            environment: [:],
            timeoutSeconds: 10
        )
        let combined = [output?.stderr ?? "", output?.stdout ?? ""].joined(separator: "\n")
        return Self.parseBundleStatus(infoPlistSigningMode: mode, codesignDetailsOutput: combined)
    }

    public func enablePersistentSigning(
        repoRoot: URL,
        appBundleURL: URL
    ) async throws -> AppUpdateApplyResult {
        let output = try await runner.run(
            executablePath: "/bin/bash",
            arguments: ["Scripts/setup-local-codesign.sh", "--resign-app", appBundleURL.path],
            workingDirectory: repoRoot,
            environment: [:],
            timeoutSeconds: 120
        )

        if output.exitCode == 0 {
            return .readyToRelaunch(appBundleURL: appBundleURL)
        }

        let combinedError = [output.stderr, output.stdout]
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if combinedError.localizedCaseInsensitiveContains("User canceled")
            || combinedError.contains("errSecUserCanceled")
            || combinedError.contains("-128") {
            throw AppUpdateError.commandFailed(
                command: "setup-local-codesign.sh",
                exitCode: output.exitCode,
                stderr: "已取消签名证书配置；当前应用仍保持原样，可随时再次点击「开启升级免密保护」。"
            )
        }

        throw AppUpdateError.commandFailed(
            command: "setup-local-codesign.sh",
            exitCode: output.exitCode,
            stderr: output.stderr.isEmpty ? output.stdout : output.stderr
        )
    }
}
