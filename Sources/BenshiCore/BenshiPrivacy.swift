import FluidAudio
import Foundation

/// Privacy hardening applied when Benshi runs as an app. FluidAudio's debug
/// log lines can include decoded text; keeping Fluidaudio at warning level
/// and off stderr keeps that out of Unified Logging and terminal output.
public enum BenshiPrivacy {
    public static func configureAppLogging() {
        AppLogger.minimumLevel = .warning
        AppLogger.mirrorsToConsole = false
    }
}

/// Error shown to the user when a model or language variant is not installed
/// and the user has turned model downloads off.
public struct ModelUnavailableOfflineError: LocalizedError {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var errorDescription: String? { message }
}
