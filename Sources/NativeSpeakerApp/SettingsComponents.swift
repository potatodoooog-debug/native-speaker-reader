import NativeSpeakerCore
import SwiftUI

struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
    }
}

struct StatusBadgePill: View {
    let title: String
    let tint: Color

    var body: some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(tint == .secondary ? .secondary : tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.12), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(tint.opacity(0.26), lineWidth: 0.5)
            }
            .lineLimit(1)
    }
}

struct SettingsKeyValueRow: View {
    let label: String
    let value: String
    var monospacedDigits: Bool = false
    var valueColor: Color = .primary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 112, alignment: .leading)
            Text(value)
                .font(.caption.weight(.medium))
                .modifier(MonospacedDigitModifier(enabled: monospacedDigits))
                .foregroundStyle(valueColor)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

struct KeychainLockedBanner: View {
    let actionTitle: String
    let isAuthorizing: Bool
    let onAuthorize: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "lock.shield.fill")
                .font(.callout)
                .foregroundStyle(.orange)
                .frame(width: 16, alignment: .center)
                .padding(.top, 1)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 12) {
                    copyColumn
                    Spacer(minLength: 8)
                    actionButton
                        .fixedSize()
                }

                VStack(alignment: .leading, spacing: 9) {
                    copyColumn
                    actionButton
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.32), lineWidth: 0.5)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isAuthorizing)
    }

    private var copyColumn: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("钥匙串访问暂未授权（已保存的 API Key 未丢失）")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text("输入开机密码后，请点弹窗最左侧「始终允许」（直接回车仅当次有效）。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var actionButton: some View {
        Button(action: onAuthorize) {
            HStack(spacing: 5) {
                if isAuthorizing {
                    ProgressView()
                        .controlSize(.mini)
                } else {
                    Image(systemName: "key.fill")
                        .font(.caption2.weight(.semibold))
                }
                Text(isAuthorizing ? "正在请求授权..." : actionTitle)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.teal.opacity(isAuthorizing ? 0.65 : 1.0), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(SettingsTactileButtonStyle(reduceMotion: reduceMotion))
        .disabled(isAuthorizing)
    }
}

struct MonospacedDigitModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.monospacedDigit()
        } else {
            content
        }
    }
}

struct SettingsTactileButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.97 : 1.0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct RegionCapsuleSwitcher: View {
    let regions: [AIProviderRegionEndpoint]
    let activeRegionID: String?
    let onSelect: (AIProviderRegionEndpoint) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(regions) { region in
                let isCurrent = region.id == activeRegionID
                Button {
                    onSelect(region)
                } label: {
                    Text(region.title)
                        .font(.caption.weight(isCurrent ? .semibold : .medium))
                        .foregroundStyle(isCurrent ? .primary : .secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            isCurrent ? Color.teal.opacity(0.16) : Color.clear,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Color.primary.opacity(0.055), in: Capsule())
        .overlay {
            Capsule()
                .stroke(Color.primary.opacity(0.10), lineWidth: 0.5)
        }
    }
}

struct SettingsChipFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for subview in subviews {
            let itemProposal = maxWidth.isFinite ? ProposedViewSize(width: maxWidth, height: nil) : .unspecified
            var size = subview.sizeThatFits(itemProposal)
            if maxWidth.isFinite {
                size.width = min(size.width, maxWidth)
            }
            if currentX > 0 && currentX + size.width > maxWidth {
                maxRowWidth = max(maxRowWidth, currentX - spacing)
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        if currentX > 0 {
            maxRowWidth = max(maxRowWidth, currentX - spacing)
        }
        let totalHeight = subviews.isEmpty ? 0 : currentY + rowHeight
        return CGSize(width: maxWidth.isFinite ? maxWidth : maxRowWidth, height: totalHeight)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let maxWidth = bounds.width
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let itemProposal = ProposedViewSize(width: maxWidth, height: nil)
            var size = subview.sizeThatFits(itemProposal)
            size.width = min(size.width, maxWidth)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
