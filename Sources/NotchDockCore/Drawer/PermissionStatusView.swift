import SwiftUI

struct PermissionStatusView: View {
    let isTrusted: Bool
    let requestAction: () -> Void
    let recheckAction: () -> Void
    let settingsAction: () -> Void

    var body: some View {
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
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(Color.primary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
