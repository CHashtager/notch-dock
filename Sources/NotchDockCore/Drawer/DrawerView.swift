import AppKit
import SwiftUI

public struct DrawerView: View {
    @ObservedObject private var viewModel: DrawerViewModel
    @ObservedObject private var preferencesStore: PreferencesStore

    private let onHeightChange: ((CGFloat) -> Void)?

    public init(viewModel: DrawerViewModel, onHeightChange: ((CGFloat) -> Void)? = nil) {
        self.viewModel = viewModel
        self.preferencesStore = viewModel.preferencesStore
        self.onHeightChange = onHeightChange
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if !viewModel.accessibilityTrusted {
                PermissionStatusView(
                    isTrusted: viewModel.accessibilityTrusted,
                    isTranslocated: viewModel.isAppTranslocated,
                    requestAction: viewModel.requestAccessibilityPermission,
                    recheckAction: viewModel.recheckAccessibilityAndRefreshIfNeeded,
                    settingsAction: viewModel.openAccessibilitySettings
                )
            }

            switch viewModel.mode {
            case .items:
                itemsGrid
            case .customize:
                customizeList
            case .settings:
                settingsSection
            }

            if viewModel.mode != .items {
                messageSection
            }

            footer
        }
        // The panel is mouse-driven; suppressing focus effects for the whole
        // hierarchy prevents stray keyboard focus rings on the controls.
        .modifier(FocusEffectHidden())
        .padding(14)
        .frame(width: 380, alignment: .topLeading)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
        )
        .background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: DrawerHeightPreferenceKey.self,
                    value: proxy.size.height
                )
            }
        )
        .onPreferenceChange(DrawerHeightPreferenceKey.self) { height in
            onHeightChange?(height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            viewModel.recheckAccessibilityAndRefreshIfNeeded()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Label("NotchDock", systemImage: "rectangle.topthird.inset.filled")
                .font(.headline)
            if viewModel.mode == .items {
                Text("\(viewModel.visibleItems.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.08), in: Capsule())
            }
            Spacer()
            Button {
                viewModel.refreshCurrentScreen()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("Refresh")
            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help("Quit NotchDock")
        }
    }

    // MARK: - Items grid

    private var itemsGrid: some View {
        Group {
            if viewModel.visibleItems.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(emptyItemsText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if viewModel.detectedItems.isEmpty == false,
                       preferencesStore.preferences.showOnlyNotchCandidates {
                        Button("Show all detected items") {
                            viewModel.showAllDetectedItems()
                        }
                        .font(.caption)
                    }
                }
                .padding(.vertical, 8)
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 56, maximum: 72), spacing: 6)],
                    spacing: 6
                ) {
                    ForEach(viewModel.visibleItems) { item in
                        MenuBarItemCell(item: item) {
                            viewModel.press(item)
                        }
                        .contextMenu {
                            Button(item.isPinned ? "Unpin" : "Pin") {
                                viewModel.togglePinned(item)
                            }
                            Button("Hide") {
                                viewModel.toggleHidden(item)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Customize

    private var customizeList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pin items to keep them handy, hide the ones you never use.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if viewModel.detectedItems.isEmpty {
                Text(emptyItemsText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ScrollView {
                    LazyVStack(spacing: 5) {
                        ForEach(viewModel.detectedItems) { item in
                            MenuBarItemRowView(
                                item: item,
                                isHidden: preferencesStore.preferences.hiddenItemIDs.contains(item.id),
                                pressAction: { viewModel.press(item) },
                                pinAction: { viewModel.togglePinned(item) },
                                hideAction: { viewModel.toggleHidden(item) }
                            )
                        }
                    }
                }
                .frame(maxHeight: 260)
            }
        }
    }

    // MARK: - Settings

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(
                "Open when hovering over the notch",
                isOn: Binding(
                    get: { preferencesStore.preferences.showOnHover },
                    set: viewModel.setShowOnHover
                )
            )
            Toggle(
                "Launch at login",
                isOn: Binding(
                    get: { preferencesStore.preferences.launchAtLogin },
                    set: viewModel.setLaunchAtLogin
                )
            )
            Toggle(
                "Show only notch-hidden items",
                isOn: Binding(
                    get: { preferencesStore.preferences.showOnlyNotchCandidates },
                    set: viewModel.setShowOnlyNotchCandidates
                )
            )
            Toggle(
                "Always include pinned items",
                isOn: Binding(
                    get: { preferencesStore.preferences.showPinnedItems },
                    set: viewModel.setShowPinnedItems
                )
            )
            Toggle(
                "Show debug frames",
                isOn: Binding(
                    get: { preferencesStore.preferences.showDebugFrames },
                    set: viewModel.setShowDebugFrames
                )
            )

            Divider()

            LabeledContent("Panel position") {
                Picker(
                    "",
                    selection: Binding(
                        get: { preferencesStore.preferences.panelPosition },
                        set: viewModel.setPanelPosition
                    )
                ) {
                    ForEach(PanelPosition.allCases) { position in
                        Text(position.title).tag(position)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
            }

            LabeledContent("Position in menu bar") {
                Picker(
                    "",
                    selection: Binding(
                        get: { preferencesStore.preferences.statusItemPlacement },
                        set: viewModel.setStatusItemPlacement
                    )
                ) {
                    ForEach(StatusItemPlacement.allCases) { placement in
                        Text(placement.title).tag(placement)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
            }

            LabeledContent("Menu bar icon") {
                Picker(
                    "",
                    selection: Binding(
                        get: { preferencesStore.preferences.statusIconStyle },
                        set: viewModel.setStatusIconStyle
                    )
                ) {
                    ForEach(StatusIconStyle.allCases) { style in
                        iconStyleLabel(style).tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
            }

            Divider()

            Text("\(viewModel.geometry.screenName) · notch \(rectDescription(viewModel.geometry.notchRect))")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .font(.caption)
    }

    @ViewBuilder
    private func iconStyleLabel(_ style: StatusIconStyle) -> some View {
        if let symbolName = style.symbolName {
            Image(systemName: symbolName)
                .help(style.title)
        } else {
            // Segmented pickers draw NSImages at native size and ignore
            // resizable(), so the app icon must be scaled down up front.
            Image(nsImage: Self.scaledAppIcon)
                .help(style.title)
        }
    }

    private static let scaledAppIcon: NSImage = {
        let size = NSSize(width: 16, height: 16)
        guard let appIcon = NSApp.applicationIconImage else {
            return NSImage(size: size)
        }
        return NSImage(size: size, flipped: false) { rect in
            appIcon.draw(in: rect)
            return true
        }
    }()

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 10) {
            if viewModel.mode == .items {
                Button {
                    viewModel.setShowOnlyNotchCandidates(
                        !preferencesStore.preferences.showOnlyNotchCandidates
                    )
                } label: {
                    Image(systemName: "ellipsis")
                }
                .buttonStyle(.borderless)
                .help(
                    preferencesStore.preferences.showOnlyNotchCandidates
                        ? "Show all detected items"
                        : "Show only notch-hidden items"
                )
            }

            Spacer()

            Button(viewModel.mode == .customize ? "Done" : "Customize…") {
                viewModel.mode = viewModel.mode == .customize ? .items : .customize
            }
            .buttonStyle(.borderless)
            .font(.caption)

            Button {
                viewModel.mode = viewModel.mode == .settings ? .items : .settings
            } label: {
                Image(systemName: "gearshape")
                    .foregroundStyle(viewModel.mode == .settings ? Color.accentColor : Color.primary)
            }
            .buttonStyle(.borderless)
            .help(viewModel.mode == .settings ? "Back to items" : "Preferences")
        }
    }

    @ViewBuilder
    private var messageSection: some View {
        if let lastMessage = viewModel.lastMessage {
            Text(lastMessage)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var emptyItemsText: String {
        viewModel.accessibilityTrusted
            ? "No matching items. Use ••• to show everything, or Customize to unhide items."
            : "Grant Accessibility access to scan the menu bar."
    }

    private func rectDescription(_ rect: CGRect?) -> String {
        guard let rect else {
            return "none"
        }
        return "\(Int(rect.width))×\(Int(rect.height))"
    }
}

private struct FocusEffectHidden: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 14.0, *) {
            content.focusEffectDisabled()
        } else {
            content
        }
    }
}

struct DrawerHeightPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct MenuBarItemCell: View {
    let item: MenuBarItemModel
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                MenuBarItemIconView(item: item, size: 24)
                Text(item.title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 4)
            .background(
                Color.primary.opacity(isHovering ? 0.12 : 0.05),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(alignment: .topTrailing) {
                if item.isPinned {
                    Image(systemName: "star.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(.yellow)
                        .padding(3)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!item.canPress || !item.isEnabled)
        .opacity(item.isEnabled ? 1 : 0.4)
        .onHover { isHovering = $0 }
        .help(item.title)
    }
}
