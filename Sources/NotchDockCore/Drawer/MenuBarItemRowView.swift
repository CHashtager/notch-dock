import SwiftUI

struct MenuBarItemRowView: View {
    let item: MenuBarItemModel
    let isHidden: Bool
    let pressAction: () -> Void
    let pinAction: () -> Void
    let hideAction: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            MenuBarItemIconView(item: item, size: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
                if let detail {
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .opacity(isHidden ? 0.45 : 1)

            Spacer(minLength: 8)

            if item.isNotchCandidate {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .help("Currently hidden behind the notch")
            }

            Button(action: pinAction) {
                Image(systemName: item.isPinned ? "star.fill" : "star")
            }
            .buttonStyle(.borderless)
            .help(item.isPinned ? "Unpin" : "Pin")

            Button(action: hideAction) {
                Image(systemName: isHidden ? "eye.slash.fill" : "eye")
            }
            .buttonStyle(.borderless)
            .help(isHidden ? "Show in panel" : "Hide from panel")

            Button(action: pressAction) {
                Image(systemName: "cursorarrow.click.2")
            }
            .buttonStyle(.borderless)
            .disabled(!item.canPress || !item.isEnabled)
            .help(item.canPress ? "Activate original item" : "AXPress is unavailable")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var detail: String? {
        guard let appName = item.appName, appName != item.title else {
            return nil
        }
        return appName
    }
}

struct MenuBarItemIconView: View {
    let item: MenuBarItemModel
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = AppIconProvider.icon(for: item) {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                Image(systemName: AppIconProvider.symbolName(for: item))
                    .font(.system(size: size * 0.72, weight: .medium))
                    .foregroundStyle(.primary)
            }
        }
        .frame(width: size, height: size)
    }
}
