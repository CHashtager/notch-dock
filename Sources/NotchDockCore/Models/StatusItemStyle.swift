import Foundation

public enum StatusItemPlacement: String, Codable, CaseIterable, Identifiable {
    case first
    case last

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .first:
            return "First (left)"
        case .last:
            return "Last (right)"
        }
    }
}

public enum StatusIconStyle: String, Codable, CaseIterable, Identifiable {
    case notch
    case chevron
    case grid
    case appIcon

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .notch:
            return "Notch"
        case .chevron:
            return "Chevron"
        case .grid:
            return "Grid"
        case .appIcon:
            return "App icon"
        }
    }

    /// SF Symbol used for the status item; nil means the app icon is used.
    public var symbolName: String? {
        switch self {
        case .notch:
            return "rectangle.topthird.inset.filled"
        case .chevron:
            return "chevron.down.square.fill"
        case .grid:
            return "square.grid.2x2"
        case .appIcon:
            return nil
        }
    }
}
