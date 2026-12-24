import NativeSpeakerCore
import SwiftUI

struct SettingsGeneralTab: View {
    @ObservedObject var viewModel: ReaderViewModel
    let onCheckForUpdates: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SettingsCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Updates")
                            .font(.subheadline.weight(.semibold))

                        VStack(spacing: 9) {
                            SettingsKeyValueRow(
                                label: "Version",
                                value: viewModel.currentAppVersionDisplay,
                                monospacedDigits: true
                            )
                            SettingsKeyValueRow(
                                label: "Install mode",
                                value: viewModel.updateInstallationMode.displayTitle
                            )
                            SettingsKeyValueRow(
                                label: "Status",
                                value: viewModel.updateSettingsStatusSummary
                            )
                            SettingsKeyValueRow(
                                label: "Update signing",
                                value: viewModel.codeSigningStatus.settingsDisplayText,
                                valueColor: viewModel.codeSigningStatus.isPersistentlySigned ? .green : .orange
                            )
                        }

                        if !viewModel.codeSigningStatus.isPersistentlySigned,
                           case .localGitRepository = viewModel.updateInstallationMode {
                            HStack(alignment: .top, spacing: 9) {
                                Image(systemName: "checkmark.shield")
                                    .font(.callout)
                                    .foregroundStyle(.teal)
                                    .frame(width: 16, alignment: .center)
                                    .padding(.top, 1)

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("开启后将在本机钥匙串生成固定签名证书（需输 1 次密码），后续 Update & Relaunch 不再弹钥匙串密码框。")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)

                                    Button {
                                        viewModel.enablePersistentLocalSigning()
                                    } label: {
                                        HStack(spacing: 6) {
                                            if viewModel.isEnablingPersistentSigning {
                                                ProgressView()
                                                    .controlSize(.mini)
                                            } else {
                                                Image(systemName: "lock.open.rotation")
                                                    .font(.caption2.weight(.semibold))
                                            }
                                            Text(viewModel.isEnablingPersistentSigning ? "正在配置签名..." : "开启升级免密保护")
                                                .font(.caption.weight(.semibold))
                                        }
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Color.teal.opacity(viewModel.isEnablingPersistentSigning ? 0.65 : 1.0),
                                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(viewModel.isEnablingPersistentSigning)

                                    if let message = viewModel.codeSigningMessage, !message.isEmpty {
                                        Text(message)
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.teal.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Color.teal.opacity(0.24), lineWidth: 0.5)
                            }
                        }

                        Divider()

                        HStack(alignment: .center) {
                            Toggle("Automatically check for updates", isOn: $viewModel.automaticallyChecksForUpdates)
                                .font(.callout)
                            Spacer()
                            Button {
                                onCheckForUpdates()
                                onDismiss()
                            } label: {
                                Label("Check for Updates...", systemImage: "arrow.triangle.2.circlepath")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                SettingsCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Privacy")
                            .font(.subheadline.weight(.semibold))

                        VStack(spacing: 9) {
                            SettingsKeyValueRow(
                                label: "Upload scope",
                                value: "Selection + nearby context only"
                            )
                            SettingsKeyValueRow(
                                label: "Speech",
                                value: "Offline by default; online voices send target phrase only"
                            )
                            SettingsKeyValueRow(
                                label: "Local processing",
                                value: "PDF text, Vision OCR, library, history & audio cache"
                            )
                            SettingsKeyValueRow(
                                label: "Update check",
                                value: "Public GitHub repository only (optional)"
                            )
                        }
                    }
                }
            }
            .frame(maxWidth: 580)
            .padding(22)
            .frame(maxWidth: .infinity)
        }
    }
}
