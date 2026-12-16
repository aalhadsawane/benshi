import CoreML
@preconcurrency import FluidAudio
import Foundation

/// Nemotron 3.5 Streaming Multilingual 0.6B — streaming RNNT in eight
/// languages. The HuggingFace repo ships a Latin-script-pruned variant and a
/// full-vocabulary variant; FluidAudio routes the language code to the right
/// one.
public actor NemotronMultilingualEngine: StreamingEngine {
    private let languageCode: String
    private let chunkMs: Int
    private let manager: StreamingNemotronMultilingualAsrManager
    private var prepared = false
    private var timingHandler: (@Sendable (Double) -> Void)?
    private var finalHandler: (@Sendable (String) -> Void)?

    public init(languageCode: String = "en-US", chunkMs: Int = 1_120) {
        self.languageCode = languageCode
        self.chunkMs = chunkMs
        let configuration = MLModelConfiguration()
        configuration.computeUnits = .cpuAndNeuralEngine
        self.manager = StreamingNemotronMultilingualAsrManager(configuration: configuration)
    }

    public func setHandlers(
        partial: @escaping @Sendable (String) -> Void,
        final: @escaping @Sendable (String) -> Void,
        timing: @escaping @Sendable (Double) -> Void
    ) async {
        self.timingHandler = timing
        self.finalHandler = final
        await manager.setPartialCallback(partial)
    }

    public func prepare(status: @escaping @Sendable (String) -> Void) async throws {
        guard !prepared else { return }
        BenshiLog.info("Preparing Nemotron Multilingual (\(languageCode), \(chunkMs)ms)…")
        status("Preparing Nemotron Multilingual…")

        let directory = try await StreamingNemotronMultilingualAsrManager.downloadVariant(
            languageCode: languageCode,
            chunkMs: chunkMs,
            to: nil,
            includeEncoder: true,
            progressHandler: { progress in
                status(EngineProgress.text("Nemotron Multilingual", progress))
            }
        )

        status("Loading Nemotron Multilingual…")
        try await manager.loadModels(from: directory)
        if languageCode.lowercased() != "auto" {
            await manager.setLanguage(languageCode)
        }
        prepared = true
        BenshiLog.info("Nemotron Multilingual ready")
    }

    public func feed(_ samples: [Float]) async {
        guard prepared, !samples.isEmpty else { return }
        do {
            let start = CFAbsoluteTimeGetCurrent()
            _ = try await manager.process(samples: samples)
            timingHandler?((CFAbsoluteTimeGetCurrent() - start) * 1_000)
        } catch {
            BenshiLog.error("Nemotron Multilingual feed failed: \(error)")
        }
    }

    public func finish() async {
        guard prepared else { return }
        do {
            let text = try await manager.finish()
            if !text.isEmpty {
                finalHandler?(text)
            }
        } catch {
            BenshiLog.error("Nemotron Multilingual finish failed: \(error)")
        }
        await manager.reset()
    }

    public func reset() async {
        await manager.reset()
    }
}
