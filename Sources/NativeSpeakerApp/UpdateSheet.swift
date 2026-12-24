import NativeSpeakerCore
#if os(macOS)
import AppKit
#endif
import SwiftUI

struct UpdateSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ReaderViewModel
    @State private var didCopyCommand = false

    var body: some View {
        NavigationStack {
            Form {
                if let updateErrorMessage = viewModel.updateErrorMessage {
                    Section {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Update Could Not Complete")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text(updateErrorMessage)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Current App") {
                    LabeledContent("Version", value: viewModel.currentAppVersionDisplay)
                    LabeledContent("Mode", value: viewModel.updateInstallationMode.displayTitle)
                    if let checkedAt = viewModel.latestUpdateCheckResult?.checkedAt {
                        LabeledContent("Last checked", value: checkedAt.formatted(date: .abbreviated, time: .shortened))
                    }
                }

                Section("Status") {
                    if viewModel.isApplyingUpdate {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                ProgressView()
                                    .controlSize(.small)
                                Text(viewModel.updateProgressMessage ?? "Updating MurMur Reader...")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            Text("The new version is built and verified before replacing MurMur Reader.app.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    } else if viewModel.isCheckingForUpdates {
                        HStack(spacing: 10) {
                            ProgressView()
                                .controlSize(.small)
                            Text("Checking for updates...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    } else if let result = viewModel.latestUpdateCheckResult {
                        if result.hasUpdate {
                            updateAvailableContent(result)
                        } else {
                            upToDateContent(result)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Check for the latest MurMur Reader updates.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button {
                                viewModel.checkForUpdates(userInitiated: true)
                            } label: {
                                Label("Check Now", systemImage: "arrow.triangle.2.circlepath")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Software Update")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                    .disabled(viewModel.isApplyingUpdate)
                }
                if !viewModel.isApplyingUpdate {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Check Again") {
                            viewModel.checkForUpdates(userInitiated: true)
                        }
                        .disabled(viewModel.isCheckingForUpdates)
                    }
                }
            }
        }
        .frame(minWidth: 480, minHeight: 380)
        .interactiveDismissDisabled(viewModel.isApplyingUpdate)
    }

    @ViewBuilder
    private func updateAvailableContent(_ result: AppUpdateCheckResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.teal)
                VStack(alignment: .leading, spacing: 3) {
                    Text(updateHeadline(for: result))
                        .font(.headline)
                    if case .localGitRepository = result.mode, result.behindCommitCount > 0 {
                        Text("\(result.behindCommitCount) new commit\(result.behindCommitCount == 1 ? "" : "s") on main")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if let latest = result.latestVersion {
                        Text("Current: \(result.currentVersion) · Latest: \(latest)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if !result.changeSummaries.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(Array(result.changeSummaries.prefix(5).enumerated()), id: \.offset) { _, line in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("•")
                                .foregroundStyle(.secondary)
                            Text(line)
                                .font(.caption)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
            }

            switch result.mode {
            case .localGitRepository:
                if result.isWorkingTreeDirty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(.orange)
                        Text("This repository has uncommitted tracked changes, so automatic update is paused to protect your edits. Commit or stash changes, or update from Terminal.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))

                    HStack(spacing: 10) {
                        copyCommandButton
                        openReleasesButton(url: result.releasePageURL)
                    }
                } else {
                    HStack(spacing: 10) {
                        Button {
                            viewModel.applyLocalUpdateAndRelaunch()
                        } label: {
                            Label("Update & Relaunch", systemImage: "arrow.triangle.2.circlepath.circle.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isApplyingUpdate || viewModel.isCheckingForUpdates)

                        copyCommandButton
                        openReleasesButton(url: result.releasePageURL)
                    }

                    Text(
                        viewModel.codeSigningStatus.isPersistentlySigned
                            ? "已启用持久签名，更新重编后将自动保持钥匙串授权，无需反复输入密码。"
                            : "当前为临时签名，更新重编后 macOS 钥匙串可能询问一次密码（建议在 Settings > General > Updates 开启「升级免密保护」）。"
                    )
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

            case .standaloneRelease:
                HStack(spacing: 10) {
                    Button {
                        openURL(result.releasePageURL)
                    } label: {
                        Label("Open GitHub Releases", systemImage: "arrow.up.right.square")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func upToDateContent(_ result: AppUpdateCheckResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 3) {
                    Text("You're up to date")
                        .font(.headline)
                    Text("MurMur Reader \(viewModel.currentAppVersion) is the latest version available.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if case .localGitRepository = result.mode, result.isWorkingTreeDirty {
                Text("Note: this local checkout currently has uncommitted tracked changes.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            HStack(spacing: 10) {
                if case .localGitRepository = result.mode {
                    copyCommandButton
                }
                openReleasesButton(url: result.releasePageURL)
            }
        }
        .padding(.vertical, 4)
    }

    private var copyCommandButton: some View {
        Button {
            if let command = viewModel.localUpdateCommandString() {
                copyToClipboard(command)
                didCopyCommand = true
                Task {
                    try? await Task.sleep(for: .seconds(2))
                    didCopyCommand = false
                }
            }
        } label: {
            Label(didCopyCommand ? "Copied" : "Copy Command", systemImage: didCopyCommand ? "checkmark" : "terminal")
        }
        .buttonStyle(.bordered)
        .disabled(viewModel.localUpdateCommandString() == nil)
    }

    private func openReleasesButton(url: URL) -> some View {
        Button("Open Releases") {
            openURL(url)
        }
        .buttonStyle(.link)
    }

    private func updateHeadline(for result: AppUpdateCheckResult) -> String {
        if let latest = result.latestVersion, latest != result.currentVersion {
            return "MurMur Reader \(latest) is available"
        }
        return "An update is available"
    }

    private func copyToClipboard(_ value: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        #endif
    }

    private func openURL(_ url: URL) {
        #if os(macOS)
        NSWorkspace.shared.open(url)
        #endif
    }
}
