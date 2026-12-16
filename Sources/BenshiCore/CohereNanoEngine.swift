import CoreML
@preconcurrency import FluidAudio
import Foundation

/// One-shot batch transcription through Cohere Nano, useful for testing and
/// for callers that already have a complete audio buffer.
public enum CohereBatch {
    public static func transcribe(
        samples: [Float],
        mode: CohereTranscriptMode = .verbatim,
        onStatus: @escaping @Sendable (DownloadUpdate) -> Void = { _ in }
    ) async throws -> String {
        let directory = try await ModelDownloader.ensureCohereModel { update in
            onStatus(update)
        }
        let models = try await CoherePipeline.loadModels(
            encoderDir: directory,
            decoderDir: directory,
            vocabDir: directory,
            model: .transcribe2Nano
        )
        let pipeline = CoherePipeline()
        let transcriptMode: CohereAsrConfig.TranscriptMode = mode == .clean ? .clean : .verbatim
        let result = try await pipeline.transcribe(
            audio: samples,
            models: models,
            language: nil,
            transcriptMode: transcriptMode
        )
        return result.text
    }
}

/// Cohere Transcribe 2.0 Nano — 450M batch encoder-decoder covering 14
/// languages with auto-detection. The model decodes a window in a fraction of
/// a second, so this engine keeps a rolling audio buffer and re-transcribes it
/// on a short cadence, committing the line on a pause.
public actor CohereNanoEngine: StreamingEngine {
    private let pipeline = CoherePipeline()
    private let transcriptMode: CohereAsrConfig.TranscriptMode
    private var models: CoherePipeline.LoadedModels?
    private var prepared = false

    private var partialHandler: (@Sendable (String) -> Void)?
    private var finalHandler: (@Sendable (String) -> Void)?
    private var timingHandler: (@Sendable (Double) -> Void)?

    // Rolling window state
    private var buffer: [Float] = []
    private var pendingSinceRun = 0
    private var generation = 0
    private var workTask: Task<Void, Never>?
    private var latestText = ""
    private var silenceSamples = 0
    private var commitPending = false

    private let sampleRate = 16_000
    private let maxWindowSeconds = 28
    private let minimumSamples = 1 * 16_000
    private let tickSamples = 7_200       // 0.45 s
    private let silenceCommitSamples = 16_000  // 1.0 s of quiet
    private let silenceRMS: Float = 0.0025

    public init(transcriptMode: CohereTranscriptMode = .verbatim) {
        switch transcriptMode {
        case .verbatim: self.transcriptMode = .verbatim
        case .clean: self.transcriptMode = .clean
        }
    }

    public func setHandlers(
        partial: @escaping @Sendable (String) -> Void,
        final: @escaping @Sendable (String) -> Void,
        timing: @escaping @Sendable (Double) -> Void
    ) async {
        self.partialHandler = partial
        self.finalHandler = final
        self.timingHandler = timing
    }

    public func prepare(status: @escaping @Sendable (String) -> Void) async throws {
        guard !prepared else { return }
        BenshiLog.info("Preparing Cohere Transcribe 2.0 Nano…")
        status("Preparing Cohere Nano…")

        let directory = try await ModelDownloader.ensureCohereModel { update in
            status(update.message)
        }

        status("Loading Cohere Nano…")
        let loaded = try await CoherePipeline.loadModels(
            encoderDir: directory,
            decoderDir: directory,
            vocabDir: directory,
            model: .transcribe2Nano
        )
        self.models = loaded
        prepared = true
        BenshiLog.info("Cohere Nano ready")
    }

    public func feed(_ samples: [Float]) async {
        guard prepared, !samples.isEmpty, models != nil else { return }

        buffer.append(contentsOf: samples)
        pendingSinceRun += samples.count

        let rms = Self.rms(samples)
        if rms < silenceRMS {
            silenceSamples += samples.count
        } else {
            silenceSamples = 0
            commitPending = false
        }

        let maxSamples = maxWindowSeconds * sampleRate
        if buffer.count > maxSamples {
            buffer.removeFirst(buffer.count - maxSamples)
        }

        if silenceSamples >= silenceCommitSamples {
            commitPending = true
            if workTask == nil {
                commit()
            }
            return
        }

        if buffer.count >= minimumSamples,
            pendingSinceRun >= tickSamples,
            workTask == nil
        {
            scheduleTranscription()
        }
    }

    public func finish() async {
        guard prepared else { return }
        if let task = workTask {
            await task.value
        }

        if !buffer.isEmpty, let models {
            do {
                let result = try await pipeline.transcribe(
                    audio: buffer,
                    models: models,
                    language: nil,
                    transcriptMode: transcriptMode
                )
                let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    finalHandler?(text)
                }
            } catch {
                BenshiLog.error("Cohere final transcribe failed: \(error)")
            }
        } else if !latestText.isEmpty {
            finalHandler?(latestText)
        }

        resetState()
    }

    public func reset() async {
        workTask?.cancel()
        workTask = nil
        resetState()
    }

    // MARK: - Rolling transcription

    private func scheduleTranscription() {
        guard let models else { return }
        let snapshot = buffer
        let generation = self.generation
        let mode = transcriptMode
        pendingSinceRun = 0
        let start = CFAbsoluteTimeGetCurrent()

        workTask = Task { [pipeline] in
            do {
                let result = try await pipeline.transcribe(
                    audio: snapshot,
                    models: models,
                    language: nil,
                    transcriptMode: mode
                )
                let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1_000
                self.handleResult(result.text, generation: generation, elapsedMs: elapsed)
            } catch {
                BenshiLog.error("Cohere transcribe failed: \(error)")
                self.handleFailure(generation: generation)
            }
        }
    }

    private func handleResult(_ text: String, generation: Int, elapsedMs: Double) {
        workTask = nil
        guard generation == self.generation else { return }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            latestText = trimmed
            timingHandler?(elapsedMs)
            partialHandler?(trimmed)
        }

        if commitPending {
            commit()
        }
    }

    private func handleFailure(generation: Int) {
        workTask = nil
        if generation == self.generation, commitPending {
            commit()
        }
    }

    private func commit() {
        guard commitPending || !latestText.isEmpty || !buffer.isEmpty else { return }
        commitPending = false
        let text = latestText
        generation += 1
        buffer.removeAll(keepingCapacity: true)
        pendingSinceRun = 0
        latestText = ""
        silenceSamples = 0
        if !text.isEmpty {
            finalHandler?(text)
        }
    }

    private func resetState() {
        buffer.removeAll()
        pendingSinceRun = 0
        latestText = ""
        silenceSamples = 0
        commitPending = false
        generation += 1
    }

    private static func rms(_ samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        var sum: Float = 0
        for sample in samples {
            sum += sample * sample
        }
        return sqrt(sum / Float(samples.count))
    }
}
