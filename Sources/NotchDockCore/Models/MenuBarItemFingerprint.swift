import Foundation

public struct MenuBarItemFingerprint: Codable, Hashable, Identifiable {
    public let sourceBundleIdentifier: String
    public let titleToken: String
    public let roleToken: String
    public let frameBucket: String
    public let traversalIndex: Int

    public var id: String {
        [
            sourceBundleIdentifier,
            titleToken,
            roleToken,
            frameBucket,
            String(traversalIndex)
        ].joined(separator: "|")
    }

    public init(
        sourceBundleIdentifier: String,
        titleToken: String,
        roleToken: String,
        frameBucket: String,
        traversalIndex: Int
    ) {
        self.sourceBundleIdentifier = sourceBundleIdentifier
        self.titleToken = titleToken
        self.roleToken = roleToken
        self.frameBucket = frameBucket
        self.traversalIndex = traversalIndex
    }
}
