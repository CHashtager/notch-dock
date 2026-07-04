import Foundation

public enum DiagnosticLogger {
    private static let logURL = URL(fileURLWithPath: "/tmp/NotchDock.log")

    public static func log(_ message: String) {
        let line = "[\(Date())] \(message)\n"
        guard let data = line.data(using: .utf8) else {
            return
        }

        if FileManager.default.fileExists(atPath: logURL.path),
           let handle = try? FileHandle(forWritingTo: logURL) {
            defer { try? handle.close() }
            try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: logURL)
        }

        NSLog("NotchDock: %@", message)
    }
}
