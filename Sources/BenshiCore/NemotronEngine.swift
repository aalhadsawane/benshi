import AVFoundation
import CoreML
@preconcurrency import FluidAudio
import Foundation

/// Nemotron Streaming 0.6B (English). Larger and slower than Parakeet EOU,
/// but noticeably more accurate. 560 ms chunks, higher-accuracy tier.
public actor NemotronEngine: StreamingEngine {
    private let manager: StreamingNemotronAsrManager
    private var prepared = false
    private var timingHandler: (@Sendable (Double) -> Void)?
    private var finalHandler: (@Sendable (String) -> Void)?

    public init(chunkSize: NemotronChunkSize = .ms560) {
        self.manager = StreamingNemotronAsrManager(requestedChunkSize: chunkSize)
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
        BenshiLog.info("Preparing Nemotron Streaming 0.6B…")
        status("Preparing Nemotron 0.6B…")

        try await manager.loadModels(
            to: nil,
            progressHandler: { progress in
                status(EngineProgress.text("Nemotron 0.6B", progress))
            }
        )

        prepared = true
        BenshiLog.info("Nemotron ready")
    }

    public func feed(_ samples: [Float]) async {
        guard prepared, !samples.isEmpty, let buffer = AudioBufferFactory.make(samples) else {
            return
        }

        do {
            let start = CFAbsoluteTimeGetCurrent()
            _ = try await manager.process(audioBuffer: buffer)
            timingHandler?((CFAbsoluteTimeGetCurrent() - start) * 1_000)
        } catch {
            BenshiLog.error("Nemotron feed failed: \(error)")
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
            BenshiLog.error("Nemotron finish failed: \(error)")
        }
        await manager.reset()
    }

    public func reset() async {
        await manager.reset()
    }
}
