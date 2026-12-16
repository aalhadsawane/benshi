import Foundation
import os

/// Metadata-only diagnostics for Benshi. Caption text is never written here
/// unless the user explicitly opts in from a terminal with
/// `BENSHI_DEBUG_TRANSCRIPTS=1`. The log file is owner-only (0600), capped in
/// size, and mirrored to Unified Logging with private data redaction.
public enum BenshiLog {
    public static let logger = Logger(subsystem: "com.aalhadsawane.benshi", category: "core")

    private static let fileURL = URL(fileURLWithPath: NSHomeDirectory())
        .appendingPathComponent("Library/Logs/Benshi.log")
    private static let queue = DispatchQueue(label: "com.aalhadsawane.benshi.log", qos: .utility)
    private static let maxFileBytes: UInt64 = 512 * 1024

    public static var transcriptDebugEnabled: Bool {
        ProcessInfo.processInfo.environment["BENSHI_DEBUG_TRANSCRIPTS"] == "1"
    }

    public static func info(_ message: String) {
        logger.info("\(message, privacy: .private)")
        append("INFO  \(stamp()) \(message)")
    }

    public static func error(_ message: String) {
        logger.error("\(message, privacy: .private)")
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

            if let attributes = try? fm.attributesOfItem(atPath: fileURL.path),
                let size = (attributes[.size] as? NSNumber)?.uint64Value,
                size > maxFileBytes
            {
                try? fm.removeItem(at: fileURL)
            }

            if !fm.fileExists(atPath: fileURL.path) {
                fm.createFile(
                    atPath: fileURL.path,
                    contents: nil,
                    attributes: [.posixPermissions: 0o600]
                )
            }
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)

            guard let handle = try? FileHandle(forWritingTo: fileURL) else { return }
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            if let data = (line + "\n").data(using: .utf8) {
                try? handle.write(contentsOf: data)
            }
        }
    }
}
