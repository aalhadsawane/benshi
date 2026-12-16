import Darwin
import FluidAudio
import Foundation

/// Privacy and security hardening applied when Benshi runs as an app.
public enum BenshiPrivacy {
    public static func configureAppLogging() {
        // FluidAudio debug log lines can include decoded text; keep its
        // logging at warning level and off stderr so nothing reaches Unified
        // Logging or a terminal by accident.
        AppLogger.minimumLevel = .warning
        AppLogger.mirrorsToConsole = false

        // Downloads always come from public Hugging Face over TLS. Ignore
        // shell registry overrides and never forward Hugging Face tokens from
        // the launching environment; Benshi's models are all public.
        ModelRegistry.baseURL = "https://huggingface.co"
        for variable in [
            "HF_TOKEN", "HUGGING_FACE_HUB_TOKEN", "HUGGINGFACEHUB_API_TOKEN",
        ] {
            unsetenv(variable)
        }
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
