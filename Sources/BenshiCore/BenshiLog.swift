import Foundation
import os

public enum BenshiLog {
    public static let logger = Logger(subsystem: "com.aalhadsawane.benshi", category: "core")

    private static let fileURL = URL(fileURLWithPath: NSHomeDirectory())
        .appendingPathComponent("Library/Logs/Benshi.log")
    private static let queue = DispatchQueue(label: "com.aalhadsawane.benshi.log")

    public static func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
        append("INFO  \(stamp()) \(message)")
    }

    public static func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
        append("ERROR \(stamp()) \(message)")
    }

    private static func stamp() -> String {
        String(format: "%.3f", Date().timeIntervalSince1970)
    }

    private static func append(_ line: String) {
        queue.async {
            let fm = FileManager.default
            try? fm.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            if !fm.fileExists(atPath: fileURL.path) {
                fm.createFile(atPath: fileURL.path, contents: nil)
            }
            guard let handle = try? FileHandle(forWritingTo: fileURL) else { return }
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            if let data = (line + "\n").data(using: .utf8) {
                try? handle.write(contentsOf: data)
            }
        }
    }
}
