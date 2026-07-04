import Foundation

public enum PanelPosition: String, Codable, CaseIterable, Identifiable {
    case belowNotch
    case belowStatusItem

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .belowNotch:
            return "Below notch"
        case .belowStatusItem:
            return "Below icon"
        }
    }
}
