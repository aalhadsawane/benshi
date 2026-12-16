import BenshiCore
import CoreMedia
import Foundation
@preconcurrency import ScreenCaptureKit

enum CaptureError: LocalizedError {
    case noDisplay

    var errorDescription: String? {
        switch self {
        case .noDisplay:
            return "No display found to capture."
        }
    }
}

@MainActor
final class SystemAudioCapture: NSObject {
    private var stream: SCStream?
    private let audioQueue = DispatchQueue(
        label: "com.aalhadsawane.benshi.audio",
        qos: .userInteractive
    )

    var onAudio: (@Sendable ([Float]) -> Void)?
    var onLevel: (@Sendable (Float) -> Void)?
    var onError: (@Sendable (Error) -> Void)?

    func start() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )
        guard let display = content.displays.first else {
            throw CaptureError.noDisplay
        }

        let filter = SCContentFilter(
            display: display,
            excludingApplications: [],
            exceptingWindows: []
        )

        let configuration = SCStreamConfiguration()
        configuration.capturesAudio = true
        configuration.captureMicrophone = false
        configuration.excludesCurrentProcessAudio = true
        configuration.sampleRate = 16_000
        configuration.channelCount = 1
        configuration.width = 2
        configuration.height = 2
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 2)
        configuration.queueDepth = 6
        configuration.showsCursor = false

        let stream = SCStream(
            filter: filter,
            configuration: configuration,
            delegate: self
        )
        try stream.addStreamOutput(
            self,
            type: .audio,
            sampleHandlerQueue: audioQueue
        )
        try await stream.startCapture()
        self.stream = stream
        BenshiLog.info("System audio capture started")
    }

    func stop() async {
        guard let stream else { return }
        self.stream = nil
        do {
            try await stream.stopCapture()
        } catch {
            BenshiLog.error("stopCapture failed: \(error)")
        }
        BenshiLog.info("System audio capture stopped")
    }
}

extension SystemAudioCapture: SCStreamOutput {
    nonisolated func stream(
        _ stream: SCStream,
        didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of type: SCStreamOutputType
    ) {
        guard type == .audio,
            let samples = Self.floatSamples(from: sampleBuffer),
            !samples.isEmpty
        else {
            return
        }

        let level = Self.rms(samples)
        Task { @MainActor [weak self] in
            self?.onAudio?(samples)
            self?.onLevel?(level)
        }
    }

    nonisolated private static func floatSamples(from sampleBuffer: CMSampleBuffer) -> [Float]? {
        guard
            let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer),
            let asbdPointer = CMAudioFormatDescriptionGetStreamBasicDescription(formatDescription)
        else {
            return nil
        }
        let asbd = asbdPointer.pointee

        var bufferList = AudioBufferList()
        var blockBuffer: CMBlockBuffer?
        let status = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            sampleBuffer,
            bufferListSizeNeededOut: nil,
            bufferListOut: &bufferList,
            bufferListSize: MemoryLayout<AudioBufferList>.size,
            blockBufferAllocator: kCFAllocatorDefault,
            blockBufferMemoryAllocator: kCFAllocatorDefault,
            flags: 0,
            blockBufferOut: &blockBuffer
        )
        guard status == noErr else { return nil }

        let buffers = UnsafeMutableAudioBufferListPointer(&bufferList)
        guard let first = buffers.first, let data = first.mData else { return nil }

        if asbd.mFormatFlags & kAudioFormatFlagIsFloat != 0 {
            let count = Int(first.mDataByteSize) / MemoryLayout<Float>.size
            guard count > 0 else { return nil }
            let pointer = data.assumingMemoryBound(to: Float.self)
            return Array(UnsafeBufferPointer(start: pointer, count: count))
        }

        if asbd.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0 {
            let count = Int(first.mDataByteSize) / MemoryLayout<Int16>.size
            guard count > 0 else { return nil }
            let pointer = data.assumingMemoryBound(to: Int16.self)
            return (0..<count).map { Float(pointer[$0]) / 32_768.0 }
        }

        return nil
    }

    nonisolated private static func rms(_ samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        var sum: Float = 0
        for sample in samples {
            sum += sample * sample
        }
        return sqrt(sum / Float(samples.count))
    }
}

extension SystemAudioCapture: SCStreamDelegate {
    nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
        let nsError = error as NSError
        if nsError.code == -3817 {
            BenshiLog.info("System audio stream stopped by user")
            return
        }
        BenshiLog.error("System audio stream stopped: \(error)")
        Task { @MainActor [weak self] in
            self?.onError?(error)
        }
    }
}
