import ApplicationServices
import Foundation

public enum MenuBarActionResult: Equatable {
    case success
    case failure(String)
}

public final class MenuBarActionService {
    public init() {}

    public func press(_ item: MenuBarItemModel) -> MenuBarActionResult {
        guard let element = item.axElement else {
            return .failure("No live Accessibility reference is available. Refresh the list and try again.")
        }

        let error = AXUIElementPerformAction(element, kAXPressAction as CFString)
        guard error == .success else {
            return .failure("AXPress failed with \(error.debugName).")
        }

        return .success
    }
}

extension AXError {
    var debugName: String {
        switch self {
        case .success:
            return "success"
        case .failure:
            return "failure"
        case .illegalArgument:
            return "illegalArgument"
        case .invalidUIElement:
            return "invalidUIElement"
        case .invalidUIElementObserver:
            return "invalidUIElementObserver"
        case .cannotComplete:
            return "cannotComplete"
        case .attributeUnsupported:
            return "attributeUnsupported"
        case .actionUnsupported:
            return "actionUnsupported"
        case .notificationUnsupported:
            return "notificationUnsupported"
        case .notImplemented:
            return "notImplemented"
        case .notificationAlreadyRegistered:
            return "notificationAlreadyRegistered"
        case .notificationNotRegistered:
            return "notificationNotRegistered"
        case .apiDisabled:
            return "apiDisabled"
        case .noValue:
            return "noValue"
        case .parameterizedAttributeUnsupported:
            return "parameterizedAttributeUnsupported"
        case .notEnoughPrecision:
            return "notEnoughPrecision"
        @unknown default:
            return "unknown(\(rawValue))"
        }
    }
}
