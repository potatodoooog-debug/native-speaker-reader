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
