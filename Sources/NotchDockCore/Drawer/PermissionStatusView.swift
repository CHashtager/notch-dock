import SwiftUI

struct PermissionStatusView: View {
    let isTrusted: Bool
    var isTranslocated: Bool = false
    let requestAction: () -> Void
    let recheckAction: () -> Void
    let settingsAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: isTrusted ? "checkmark.seal.fill" : "lock.trianglebadge.exclamationmark")
                    .foregroundStyle(isTrusted ? .green : .orange)

                Text(isTrusted ? "Accessibility enabled" : "Accessibility needed")
                    .font(.caption)
                    .fontWeight(.medium)

                Spacer()

                if !isTrusted {
                    Button("Request", action: requestAction)
                        .font(.caption)
                    Button("Recheck", action: recheckAction)
                        .font(.caption)
                    Button {
                        settingsAction()
                    } label: {
                        Image(systemName: "gear")
                    }
                    .buttonStyle(.borderless)
                    .help("Open Privacy & Security")
                }
            }

            if !isTrusted, isTranslocated {
                Label {
                    Text("macOS is running NotchDock from a temporary location, so Accessibility access cannot be granted. Move NotchDock.app to the Applications folder with Finder, then launch it from there.")
                        .font(.caption2)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                }
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(Color.primary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
