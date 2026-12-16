import AVFoundation
import CoreMedia
import Foundation
import Speech

public enum AppleSpeechError: LocalizedError {
    case unavailable
    case unsupportedLocale(String)
    case assetsUnavailable(String)
    case downloadsDisabled(String)
    case audioFormat

    public var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Apple SpeechAnalyzer is not available on this Mac."
        case .unsupportedLocale(let code):
            return "Apple SpeechAnalyzer does not support \(code) on this Mac."
        case .assetsUnavailable(let name):
            return "Apple Speech assets for \(name) are not installed and could not be requested."
        case .downloadsDisabled(let name):
            return "Apple Speech assets for \(name) aren't installed, and model downloads are turned off. Enable Allow model downloads or pick an installed locale."
        case .audioFormat:
            return "Could not create a compatible audio buffer for Apple Speech."
        }
    }
}

/// Apple's built-in SpeechAnalyzer + SpeechTranscriber. The model ships with
/// the OS / is managed by AssetInventory, so there is no app download. Audio
/// is streamed in 16 kHz buffers and results arrive as volatile guesses that
/// are later finalized.
public actor AppleSpeechEngine: StreamingEngine {
    private let languageCode: String
    private let allowsDownloads: Bool
    private var transcriber: SpeechTranscriber?
    private var analyzer: SpeechAnalyzer?
    private var analyzerFormat: AVAudioFormat?
    private var inputBuilder: AsyncStream<AnalyzerInput>.Continuation?
    private var resultsTask: Task<Void, Never>?
    private var prepared = false

    private var finalizedText = ""
    private var volatileText = ""
    private var lastEmittedFinal = ""
    private var partialHandler: (@Sendable (String) -> Void)?
    private var finalHandler: (@Sendable (String) -> Void)?
    private var timingHandler: (@Sendable (Double) -> Void)?

    private static let sourceFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32,
        sampleRate: 16_000,
        channels: 1,
        interleaved: false
    )!

    public init(languageCode: String = "en-US", allowsDownloads: Bool = true) {
        self.languageCode = languageCode
        self.allowsDownloads = allowsDownloads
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
        guard SpeechTranscriber.isAvailable else {
            throw AppleSpeechError.unavailable
        }

        status("Preparing Apple Speech…")
        let requested = Locale(identifier: languageCode)
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: requested)
        else {
            throw AppleSpeechError.unsupportedLocale(languageCode)
        }
        let displayName = locale.localizedString(forIdentifier: locale.identifier)
            ?? locale.identifier

        let transcriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults, .fastResults],
            attributeOptions: []
        )

        let installed = await SpeechTranscriber.installedLocales
        if !installed.contains(where: { $0.identifier == locale.identifier }) {
            guard allowsDownloads else {
                throw AppleSpeechError.downloadsDisabled(displayName)
            }
            status("Downloading Apple Speech assets for \(displayName)…")
            guard
                let request = try await AssetInventory.assetInstallationRequest(
                    supporting: [transcriber]
                )
            else {
                throw AppleSpeechError.assetsUnavailable(displayName)
            }
            try await request.downloadAndInstall()
        }

        let format =
            await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber])
            ?? AVAudioFormat(
                commonFormat: .pcmFormatInt16,
                sampleRate: 16_000,
                channels: 1,
                interleaved: false
            )!
        guard format.sampleRate == 16_000, format.channelCount == 1 else {
            throw AppleSpeechError.audioFormat
        }

        let analyzer = SpeechAnalyzer(modules: [transcriber])
        let (stream, builder) = AsyncStream<AnalyzerInput>.makeStream()
        finalizedText = ""
        volatileText = ""
        lastEmittedFinal = ""

        let resultsTask = Task { [weak self] in
            do {
                for try await result in transcriber.results {
                    await self?.handle(result: result)
                }
            } catch {
                BenshiLog.error("Apple Speech results failed: \(error)")
            }
        }

        do {
            try await analyzer.start(inputSequence: stream)
        } catch {
            resultsTask.cancel()
            builder.finish()
            throw error
        }

        self.transcriber = transcriber
        self.analyzer = analyzer
        self.analyzerFormat = format
        self.inputBuilder = builder
        self.resultsTask = resultsTask
        self.prepared = true
        BenshiLog.info("Apple SpeechAnalyzer ready (\(locale.identifier), \(format))")
    }

    public func feed(_ samples: [Float]) async {
        guard prepared, let format = analyzerFormat, let builder = inputBuilder,
            !samples.isEmpty
        else { return }
        guard let buffer = Self.makeBuffer(samples, format: format) else {
            BenshiLog.error("Apple Speech could not create an audio buffer")
            return
        }
        builder.yield(AnalyzerInput(buffer: buffer))
    }

    public func finish() async {
        guard prepared else { return }
        prepared = false
        inputBuilder?.finish()
        inputBuilder = nil

        do {
            try await analyzer?.finalizeAndFinishThroughEndOfInput()
        } catch {
            BenshiLog.error("Apple Speech finalize failed: \(error)")
        }
        if let resultsTask {
            _ = await resultsTask.result
        }
        resultsTask = nil

        let display = compact(finalizedText + volatileText)
        if !display.isEmpty, display != lastEmittedFinal {
            finalHandler?(display)
        }

        analyzer = nil
        transcriber = nil
        analyzerFormat = nil
        finalizedText = ""
        volatileText = ""
        lastEmittedFinal = ""
    }

    public func reset() async {
        resultsTask?.cancel()
        resultsTask = nil
        inputBuilder?.finish()
        inputBuilder = nil
        analyzer = nil
        transcriber = nil
        analyzerFormat = nil
        prepared = false
        finalizedText = ""
        volatileText = ""
        lastEmittedFinal = ""
    }

    // MARK: - Results

    private func handle(result: SpeechTranscriber.Result) {
        let piece = String(result.text.characters)
        if result.isFinal {
            finalizedText += piece
            volatileText = ""
            let display = compact(finalizedText)
            lastEmittedFinal = display
            if !display.isEmpty {
                finalHandler?(display)
            }
        } else {
            volatileText = piece
            let display = compact(finalizedText + volatileText)
            if !display.isEmpty {
                partialHandler?(display)
            }
        }
    }

    /// Keep callbacks bounded for multi-hour sessions. The formatter only
    /// shows the last few lines anyway.
    private func compact(_ text: String) -> String {
        let limit = 1_200
        guard text.count > limit + 800 else { return text }
        let start = text.index(text.startIndex, offsetBy: text.count - limit)
        if let boundary = text[start...].firstIndex(where: { $0.isWhitespace }) {
            return String(text[text.index(after: boundary)...])
        }
        return String(text[start...])
    }

    // MARK: - Audio

    private static func makeBuffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard
            let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: AVAudioFrameCount(samples.count)
            )
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)

        switch format.commonFormat {
        case .pcmFormatInt16:
            guard let channel = buffer.int16ChannelData?[0] else { return nil }
            for (index, sample) in samples.enumerated() {
                let value = sample.isFinite ? max(-1, min(1, sample)) : 0
                channel[index] = Int16(clamping: Int((value * 32_767).rounded()))
            }
            return buffer

        case .pcmFormatFloat32:
            guard let channel = buffer.floatChannelData?[0] else { return nil }
            samples.withUnsafeBufferPointer { source in
                guard let base = source.baseAddress else { return }
                channel.update(from: base, count: samples.count)
            }
            return buffer

        default:
            return nil
        }
    }
}
