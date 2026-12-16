import Foundation

/// Common surface for every streaming ASR backend.
public protocol StreamingEngine: Actor {
    func setHandlers(
        partial: @escaping @Sendable (String) -> Void,
        final: @escaping @Sendable (String) -> Void,
        timing: @escaping @Sendable (Double) -> Void
    ) async

    /// Download (if needed), load, and warm the model. `status` is called from
    /// arbitrary queues with a human-readable progress string.
    func prepare(status: @escaping @Sendable (String) -> Void) async throws

    /// Feed 16 kHz mono Float32 samples. Engines buffer internally.
    func feed(_ samples: [Float]) async

    /// Flush remaining audio and deliver the final transcript.
    func finish() async

    /// Clear decoding state without unloading models.
    func reset() async
}
