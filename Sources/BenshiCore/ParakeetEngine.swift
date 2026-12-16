import AVFoundation
import CoreML
@preconcurrency import FluidAudio
import Foundation

/// Parakeet EOU 120M — the low-latency English streaming model (160 ms chunks).
public actor ParakeetEngine: StreamingEngine {
    private let manager: StreamingEouAsrManager
    private var prepared = false
    private var timingHandler: (@Sendable (Double) -> Void)?
    private var finalHandler: (@Sendable (String) -> Void)?
    private var rearmContinuation: AsyncStream<Void>.Continuation?
    private var rearmTask: Task<Void, Never>?

    public init(chunkSize: StreamingChunkSize = .ms160) {
        let configuration = MLModelConfiguration()
        configuration.computeUnits = .all
        self.manager = StreamingEouAsrManager(
            configuration: configuration,
            chunkSize: chunkSize,
            eouDebounceMs: 500
        )
    }

    public func setHandlers(
        partial: @escaping @Sendable (String) -> Void,
        final: @escaping @Sendable (String) -> Void,
        timing: @escaping @Sendable (Double) -> Void
    ) async {
        self.timingHandler = timing
        self.finalHandler = final

        rearmContinuation?.finish()
        rearmTask?.cancel()

        let (rearmStream, rearmContinuation) = AsyncStream<Void>.makeStream()
        self.rearmContinuation = rearmContinuation
        self.rearmTask = Task { [weak self] in
            for await _ in rearmStream {
                guard let self else { break }
                await self.rearmAfterEou()
            }
        }

        await manager.setPartialCallback(partial)
        await manager.setEouCallback { text in
            final(text)
            rearmContinuation.yield(())
        }
    }

    public func prepare(status: @escaping @Sendable (String) -> Void) async throws {
        guard !prepared else { return }
        BenshiLog.info("Preparing Parakeet EOU…")
        status("Preparing Parakeet EOU…")

        try await manager.loadModels(
            to: nil,
            progressHandler: { progress in
                status(EngineProgress.text("Parakeet EOU", progress))
            }
        )

        prepared = true
        BenshiLog.info("Parakeet ready")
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
            BenshiLog.error("Parakeet feed failed: \(error)")
        }
    }

    public func finish() async {
        rearmContinuation?.finish()
        rearmContinuation = nil
        rearmTask?.cancel()
        rearmTask = nil

        guard prepared else { return }
        do {
            let text = try await manager.finish()
            if !text.isEmpty {
                finalHandler?(text)
            }
        } catch {
            BenshiLog.error("Parakeet finish failed: \(error)")
        }
        await manager.reset()
    }

    public func reset() async {
        await manager.reset()
    }

    private func rearmAfterEou() async {
        do {
            try await manager.rearm(keepTranscript: true)
            BenshiLog.info("Rearmed after EOU")
        } catch {
            BenshiLog.error("Rearm failed: \(error)")
        }
    }
}
