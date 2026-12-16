@preconcurrency import AVFoundation
import Foundation

public enum AudioFileError: LocalizedError {
    case unsupportedFormat
    case converterFailed(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedFormat: return "Unsupported audio format."
        case .converterFailed(let message): return "Audio conversion failed: \(message)"
        }
    }
}

public enum AudioFileLoader {
    /// Load any audio file as 16 kHz mono Float32 samples.
    public static func load16kMono(url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let sourceFormat = file.processingFormat

        guard
            let targetFormat = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: 16_000,
                channels: 1,
                interleaved: false
            )
        else {
            throw AudioFileError.unsupportedFormat
        }

        let sourceFrames = AVAudioFrameCount(file.length)
        guard
            let sourceBuffer = AVAudioPCMBuffer(
                pcmFormat: sourceFormat,
                frameCapacity: sourceFrames
            )
        else {
            throw AudioFileError.unsupportedFormat
        }
        try file.read(into: sourceBuffer)

        if sourceFormat.sampleRate == 16_000,
            sourceFormat.channelCount == 1,
            sourceFormat.commonFormat == .pcmFormatFloat32,
            let channel = sourceBuffer.floatChannelData?[0]
        {
            return Array(
                UnsafeBufferPointer(start: channel, count: Int(sourceBuffer.frameLength))
            )
        }

        guard let converter = AVAudioConverter(from: sourceFormat, to: targetFormat) else {
            throw AudioFileError.converterFailed("could not create converter")
        }

        let ratio = targetFormat.sampleRate / sourceFormat.sampleRate
        let outputCapacity = AVAudioFrameCount(
            Double(sourceBuffer.frameLength) * ratio + 32
        )
        guard
            let outputBuffer = AVAudioPCMBuffer(
                pcmFormat: targetFormat,
                frameCapacity: outputCapacity
            )
        else {
            throw AudioFileError.unsupportedFormat
        }

        let inputState = ConverterInputState()
        var conversionError: NSError?
        let inputBlock: AVAudioConverterInputBlock = { _, status in
            if inputState.supplied {
                status.pointee = .endOfStream
                return nil
            }
            inputState.supplied = true
            status.pointee = .haveData
            return sourceBuffer
        }

        let result = converter.convert(
            to: outputBuffer,
            error: &conversionError,
            withInputFrom: inputBlock
        )
        if let conversionError {
            throw AudioFileError.converterFailed(conversionError.localizedDescription)
        }
        guard result != .error, let channel = outputBuffer.floatChannelData?[0] else {
            throw AudioFileError.converterFailed("converter returned no data")
        }

        return Array(
            UnsafeBufferPointer(start: channel, count: Int(outputBuffer.frameLength))
        )
    }
}

/// Synchronous converter input state. AVAudioConverter calls the block on the
/// calling thread, so no locking is needed; `@unchecked Sendable` satisfies the
/// SDK's closure annotation.
private final class ConverterInputState: @unchecked Sendable {
    var supplied = false
}
