import CoreML
import FluidAudio
import Foundation

public struct DownloadUpdate: Sendable {
    public let fraction: Double
    public let message: String

    public init(fraction: Double, message: String) {
        self.fraction = fraction
        self.message = message
    }
}

public struct ModelInstallInfo: Sendable {
    public let installed: Bool
    public let bytes: Int64

    public init(installed: Bool, bytes: Int64) {
        self.installed = installed
        self.bytes = bytes
    }

    public var formattedSize: String {
        ModelStorage.formatBytes(bytes)
    }
}

public enum ModelStorage {
    private static var fileManager: FileManager { FileManager.default }

    public static func modelsDirectory() -> URL {
        let base =
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser.appendingPathComponent(
                "Library/Application Support")
        return base.appendingPathComponent("FluidAudio/Models", isDirectory: true)
    }

    public static func rootDirectory(for model: ASRModel) -> URL {
        switch model {
        case .parakeetEou:
            return modelsDirectory().appendingPathComponent("parakeet-eou-streaming", isDirectory: true)
        case .nemotronEnglish:
            return modelsDirectory().appendingPathComponent("nemotron-streaming", isDirectory: true)
        case .nemotronMultilingual:
            return modelsDirectory().appendingPathComponent("nemotron-multilingual", isDirectory: true)
        case .cohereNano:
            return modelsDirectory().appendingPathComponent(
                "cohere-transcribe-2.0-nano", isDirectory: true)
        case .appleSpeech:
            return modelsDirectory().appendingPathComponent("apple-speech", isDirectory: true)
        }
    }

    public static func cohereModelDirectory() -> URL {
        rootDirectory(for: .cohereNano).appendingPathComponent("q8", isDirectory: true)
    }

    public static func nemotronMultilingualVariantDirectory(
        language: String,
        chunkMs: Int
    ) -> URL {
        let langDir = StreamingNemotronMultilingualAsrManager.languageDirectory(for: language)
        return rootDirectory(for: .nemotronMultilingual)
            .appendingPathComponent(langDir, isDirectory: true)
            .appendingPathComponent("\(chunkMs)ms", isDirectory: true)
    }

    public static func info(for model: ASRModel) -> ModelInstallInfo {
        let root = rootDirectory(for: model)
        let installed: Bool

        switch model {
        case .parakeetEou:
            let direct = root.appendingPathComponent("160ms/streaming_encoder.mlmodelc")
            let nested = root.appendingPathComponent(
                "parakeet-eou-streaming/160ms/streaming_encoder.mlmodelc")
            installed =
                fileManager.fileExists(atPath: direct.path)
                || fileManager.fileExists(atPath: nested.path)
        case .nemotronEnglish:
            let decoder = root.appendingPathComponent("560ms/decoder_joint.mlmodelc")
            let encoder = root.appendingPathComponent("560ms/encoder")
            installed =
                fileManager.fileExists(atPath: decoder.path)
                && fileManager.fileExists(atPath: encoder.path)
        case .nemotronMultilingual:
            installed = directorySize(root) > 50_000_000
        case .cohereNano:
            let q8 = cohereModelDirectory()
            let encoder = q8.appendingPathComponent("cohere_encoder.mlmodelc")
            let decoder = q8.appendingPathComponent("cohere_decoder_cache_external_v3.mlmodelc")
            let vocab = q8.appendingPathComponent("vocab.json")
            installed =
                fileManager.fileExists(atPath: encoder.path)
                && fileManager.fileExists(atPath: decoder.path)
                && fileManager.fileExists(atPath: vocab.path)
        case .appleSpeech:
            installed = true
        }

        let bytes = installed ? directorySize(root) : 0
        return ModelInstallInfo(installed: installed, bytes: bytes)
    }

    public static func remove(_ model: ASRModel) throws {
        guard !model.isBuiltIn else { return }
        let root = rootDirectory(for: model)
        if fileManager.fileExists(atPath: root.path) {
            try fileManager.removeItem(at: root)
        }
    }

    public static func directorySize(_ url: URL) -> Int64 {
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return 0
        }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard
                let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                values.isRegularFile == true
            else { continue }
            total += Int64(values.fileSize ?? 0)
        }
        return total
    }

    public static func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

public enum ModelDownloader {
    /// Progress-reporting download that does not leave the model loaded.
    public static func download(
        _ model: ASRModel,
        language: String = "en-US",
        chunkMs: Int = 1_120,
        onUpdate: @escaping @Sendable (DownloadUpdate) -> Void
    ) async throws {
        switch model {
        case .parakeetEou:
            if ModelStorage.info(for: model).installed {
                onUpdate(DownloadUpdate(fraction: 1, message: "Parakeet EOU is installed"))
                return
            }
            let configuration = MLModelConfiguration()
            configuration.computeUnits = .all
            let manager = StreamingEouAsrManager(
                configuration: configuration,
                chunkSize: .ms160,
                eouDebounceMs: 500
            )
            try await manager.loadModels(
                to: nil,
                progressHandler: progressHandler(for: model, onUpdate: onUpdate)
            )
            await manager.cleanup()

        case .nemotronEnglish:
            if ModelStorage.info(for: model).installed {
                onUpdate(DownloadUpdate(fraction: 1, message: "Nemotron 0.6B is installed"))
                return
            }
            let manager = StreamingNemotronAsrManager(requestedChunkSize: .ms560)
            try await manager.loadModels(
                to: nil,
                progressHandler: progressHandler(for: model, onUpdate: onUpdate)
            )
            await manager.cleanup()

        case .nemotronMultilingual:
            let directory = ModelStorage.nemotronMultilingualVariantDirectory(
                language: language, chunkMs: chunkMs)
            let marker = directory.appendingPathComponent("metadata.json")
            if FileManager.default.fileExists(atPath: marker.path) {
                onUpdate(DownloadUpdate(fraction: 1, message: "Variant is already installed"))
                return
            }
            _ = try await StreamingNemotronMultilingualAsrManager.downloadVariant(
                languageCode: language,
                chunkMs: chunkMs,
                to: nil,
                includeEncoder: true,
                progressHandler: progressHandler(for: model, onUpdate: onUpdate)
            )

        case .cohereNano:
            _ = try await ensureCohereModel { update in
                onUpdate(update)
            }

        case .appleSpeech:
            onUpdate(DownloadUpdate(fraction: 1, message: "Apple SpeechAnalyzer is built in"))
        }
    }

    /// Ensures Cohere Transcribe 2.0 Nano's encoder, decoder and vocabulary are
    /// present, downloading only the three artifacts the pipeline loads.
    public static func ensureCohereModel(
        onUpdate: @escaping @Sendable (DownloadUpdate) -> Void = { _ in }
    ) async throws -> URL {
        let q8 = ModelStorage.cohereModelDirectory()
        if ModelStorage.info(for: .cohereNano).installed {
            onUpdate(DownloadUpdate(fraction: 1, message: "Cohere Nano is installed"))
            return q8
        }

        let repoRoot = ModelStorage.rootDirectory(for: .cohereNano)
        let keep: [String] = [
            "q8/cohere_encoder.mlmodelc",
            "q8/cohere_decoder_cache_external_v3.mlmodelc",
            "q8/vocab.json",
        ]
        let shouldSkip: @Sendable (String) -> Bool = { path in
            if path == "q8" { return false }
            return !keep.contains { path == $0 || path.hasPrefix($0 + "/") }
        }

        try await ModelHub.download(
            .cohereTranscribe2NanoCoreml,
            subdirectory: "q8",
            to: repoRoot,
            progressHandler: progressHandler(for: .cohereNano, onUpdate: onUpdate),
            shouldSkip: shouldSkip
        )

        guard ModelStorage.info(for: .cohereNano).installed else {
            throw CohereEngineError.downloadIncomplete
        }
        return q8
    }

    private static func progressHandler(
        for model: ASRModel,
        onUpdate: @escaping @Sendable (DownloadUpdate) -> Void
    ) -> ProgressHandler {
        let label =
            model == .cohereNano ? "Cohere Nano" : model.displayName
        return { progress in
            onUpdate(
                DownloadUpdate(
                    fraction: progress.fractionCompleted,
                    message: EngineProgress.text(label, progress)
                )
            )
        }
    }
}

public enum CohereEngineError: LocalizedError {
    case downloadIncomplete

    public var errorDescription: String? {
        switch self {
        case .downloadIncomplete:
            return "The Cohere Nano model files are incomplete. Delete and download again."
        }
    }
}
