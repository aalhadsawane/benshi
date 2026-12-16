import AppKit
import BenshiCore
import Combine
import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var isRunning = false
    @Published var isPreparing = false
    @Published var status = "Ready"
    @Published var prepareStatus = ""
    @Published var captionLines: [String] = []
    @Published var level: Float = 0
    @Published var asrMs: Double = 0
    @Published var lastError: String?
    @Published var selectedModel: ASRModel = .parakeetEou
    @Published var installedInfo: [ASRModel: ModelInstallInfo] = [:]
    @Published var downloadingModels: Set<ASRModel> = []
    @Published var downloadProgress: [ASRModel: Double] = [:]
    @Published var downloadStatus: [ASRModel: String] = [:]
    @Published var modelErrors: [ASRModel: String] = [:]

    let settings: CaptionSettingsStore

    private let capture = SystemAudioCapture()
    private var engine: (any StreamingEngine)?
    private var preparedModel: ASRModel?
    private var preparedSignature: String?
    private var audioContinuation: AsyncStream<[Float]>.Continuation?
    private var feedTask: Task<Void, Never>?
    private var overlay: OverlayController?
    private var cancellables = Set<AnyCancellable>()

    private var rawTranscript = ""
    private var rawIsFinal = false
    private var lastPartialLine = ""
    private var lastPartialLog = Date.distantPast

    static let modelKey = "benshi.selectedModel"

    init(settings: CaptionSettingsStore? = nil) {
        self.settings = settings ?? CaptionSettingsStore()

        if let saved = UserDefaults.standard.string(forKey: Self.modelKey)
            .flatMap(ASRModel.init(rawValue:)),
            saved.isAvailable
        {
            selectedModel = saved
        }

        refreshModelStates()

        self.settings.$style
            .sink { [weak self] _ in
                Task { @MainActor in self?.reflow() }
            }
            .store(in: &cancellables)

        self.settings.$modelOptions
            .sink { [weak self] _ in
                Task { @MainActor in self?.engineOptionsChanged() }
            }
            .store(in: &cancellables)

        if CommandLine.arguments.contains("--preview") {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(1))
                guard let self else { return }
                self.rawTranscript =
                    "The quick brown fox jumps over the lazy dog. Benshi turns anything on your Mac into live subtitles, fully on-device."
                self.rawIsFinal = true
                self.reflow()
                self.level = 0.12
                self.status = "Preview"
                if self.overlay == nil {
                    self.overlay = OverlayController(state: self)
                }
                self.overlay?.show()
            }
        } else if CommandLine.arguments.contains("--autostart") {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(1))
                guard let self, !self.isRunning else { return }
                await self.start()
            }
        }
    }

    // MARK: - Derived layout

    var screenWidth: CGFloat {
        NSScreen.main?.visibleFrame.width ?? 1_440
    }

    var metrics: CaptionMetrics {
        CaptionMetrics(style: settings.style, screenWidth: screenWidth)
    }

    var formatter: CaptionFormatter {
        CaptionFormatter(maxWidth: metrics.lineTextWidth, style: settings.style)
    }

    var activeText: String {
        captionLines.joined(separator: " ")
    }

    var isBusy: Bool {
        isRunning || isPreparing
    }

    var selectedModelInfo: ModelInstallInfo {
        installedInfo[selectedModel] ?? ModelInstallInfo(installed: false, bytes: 0)
    }

    var modelSummary: String {
        "\(selectedModel.displayName) · \(selectedModel.languages) · \(selectedModel.latency)"
    }

    // MARK: - Captions

    func toggle() {
        guard !isPreparing else { return }
        Task {
            if isRunning {
                await stop()
            } else {
                await start()
            }
        }
    }

    func start() async {
        guard !isRunning, !isPreparing else { return }
        isPreparing = true
        lastError = nil
        rawTranscript = ""
        rawIsFinal = false
        captionLines = []
        prepareStatus = "Preparing \(selectedModel.displayName)…"
        status = prepareStatus

        audioContinuation?.finish()
        audioContinuation = nil
        feedTask?.cancel()
        feedTask = nil

        let options = settings.modelOptions.engineOptions()
        let signature = Self.signature(model: selectedModel, options: options)
        let activeEngine: any StreamingEngine

        if let existing = engine, preparedModel == selectedModel, preparedSignature == signature {
            activeEngine = existing
        } else {
            engine = nil
            preparedModel = nil
            preparedSignature = nil
            let newEngine = ASREngineFactory.makeEngine(for: selectedModel, options: options)
            engine = newEngine
            preparedModel = selectedModel
            preparedSignature = signature
            activeEngine = newEngine
        }

        do {
            try await activeEngine.prepare(status: { [weak self] message in
                Task { @MainActor in
                    guard let self, self.prepareStatus != message else { return }
                    self.prepareStatus = message
                    self.status = message
                }
            })

            await activeEngine.setHandlers(
                partial: { [weak self] text in
                    Task { @MainActor in self?.handlePartial(text) }
                },
                final: { [weak self] text in
                    Task { @MainActor in self?.handleFinal(text) }
                },
                timing: { [weak self] milliseconds in
                    Task { @MainActor in self?.asrMs = milliseconds }
                }
            )

            let (stream, continuation) = AsyncStream<[Float]>.makeStream()
            audioContinuation = continuation
            feedTask = Task { [activeEngine] in
                for await samples in stream {
                    await activeEngine.feed(samples)
                }
            }

            capture.onAudio = { samples in
                continuation.yield(samples)
            }
            capture.onLevel = { [weak self] level in
                Task { @MainActor in self?.level = level }
            }
            capture.onError = { [weak self] error in
                Task { @MainActor in self?.fail(error) }
            }

            status = "Starting system audio…"
            try await capture.start()

            isRunning = true
            isPreparing = false
            prepareStatus = ""
            status = "Listening"
            if overlay == nil {
                overlay = OverlayController(state: self)
            }
            overlay?.show()
            refreshModelStates()
            BenshiLog.info("Benshi started with \(selectedModel.displayName)")
        } catch {
            isPreparing = false
            engine = nil
            preparedModel = nil
            preparedSignature = nil
            fail(error)
        }
    }

    func stop() async {
        guard isRunning else { return }
        status = "Stopping…"
        isRunning = false

        await capture.stop()
        audioContinuation?.finish()
        audioContinuation = nil
        feedTask?.cancel()
        feedTask = nil
        await engine?.finish()

        overlay?.hide()
        rawTranscript = ""
        rawIsFinal = false
        captionLines = []
        lastPartialLine = ""
        level = 0
        status = "Ready"
        refreshModelStates()
        BenshiLog.info("Benshi stopped")
    }

    private func handlePartial(_ text: String) {
        rawTranscript = text
        rawIsFinal = false
        reflow()
        let tail = captionLines.last ?? ""
        if tail != lastPartialLine, Date().timeIntervalSince(lastPartialLog) > 0.3 {
            lastPartialLine = tail
            lastPartialLog = Date()
            BenshiLog.info("PARTIAL: \(captionLines.joined(separator: " / "))")
        }
    }

    private func handleFinal(_ text: String) {
        guard !text.isEmpty else { return }
        rawTranscript = text
        rawIsFinal = true
        reflow()
        lastPartialLine = captionLines.last ?? ""
        BenshiLog.info("FINAL: \(captionLines.joined(separator: " / "))")
    }

    func reflow() {
        guard !rawTranscript.isEmpty else {
            if !captionLines.isEmpty { captionLines = [] }
            return
        }
        let lines = formatter.lines(for: rawTranscript, includeTrailingPartial: rawIsFinal)
        if lines != captionLines {
            captionLines = lines
        }
    }

    private static func signature(model: ASRModel, options: EngineOptions) -> String {
        "\(model.rawValue)|\(options.languageCode)|\(options.nemotronChunkMs)|\(options.cohereTranscriptMode.rawValue)"
    }

    private func engineOptionsChanged() {
        guard !isBusy else { return }
        engine = nil
        preparedModel = nil
        preparedSignature = nil
    }

    // MARK: - Models

    func refreshModelStates() {
        var info: [ASRModel: ModelInstallInfo] = [:]
        for model in ASRModel.allCases {
            info[model] = ModelStorage.info(for: model)
        }
        installedInfo = info
    }

    func selectModel(_ model: ASRModel) {
        guard !isBusy, !downloadingModels.contains(model) else { return }
        guard model != selectedModel else { return }
        selectedModel = model
        UserDefaults.standard.set(model.rawValue, forKey: Self.modelKey)
        engine = nil
        preparedModel = nil
        preparedSignature = nil
        lastError = nil
        status = "Ready"
        BenshiLog.info("Model selected: \(model.displayName)")
    }

    func downloadModel(_ model: ASRModel) {
        guard !isBusy, !downloadingModels.contains(model) else { return }
        if installedInfo[model]?.installed ?? false {
            // Nemotron Multilingual can have the repo installed while the
            // selected language/chunk variant is still missing.
            if model == .nemotronMultilingual {
                let variant = ModelStorage.nemotronMultilingualVariantDirectory(
                    language: settings.modelOptions.languageCode,
                    chunkMs: settings.modelOptions.nemotronChunkMs
                )
                guard
                    !FileManager.default.fileExists(
                        atPath: variant.appendingPathComponent("metadata.json").path)
                else { return }
            } else {
                return
            }
        }

        downloadingModels.insert(model)
        modelErrors[model] = nil
        downloadProgress[model] = 0
        downloadStatus[model] = "Starting download…"

        let language = settings.modelOptions.languageCode
        let chunkMs = settings.modelOptions.nemotronChunkMs

        Task { [weak self] in
            do {
                try await ModelDownloader.download(
                    model,
                    language: language,
                    chunkMs: chunkMs
                ) { [weak self] update in
                    Task { @MainActor in
                        guard let self, self.downloadingModels.contains(model) else { return }
                        self.downloadProgress[model] = update.fraction
                        self.downloadStatus[model] = update.message
                    }
                }
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.downloadingModels.remove(model)
                    self.downloadProgress[model] = 1
                    self.downloadStatus[model] = "Installed"
                    self.modelErrors[model] = nil
                    self.refreshModelStates()
                }
            } catch {
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.downloadingModels.remove(model)
                    self.downloadProgress[model] = nil
                    self.downloadStatus[model] = nil
                    self.modelErrors[model] = error.localizedDescription
                }
            }
        }
    }

    func deleteModel(_ model: ASRModel) {
        guard !isBusy, !downloadingModels.contains(model) else { return }
        do {
            try ModelStorage.remove(model)
            if preparedModel == model {
                engine = nil
                preparedModel = nil
                preparedSignature = nil
            }
            modelErrors[model] = nil
            downloadProgress[model] = nil
            downloadStatus[model] = nil
            refreshModelStates()
            BenshiLog.info("Deleted model cache: \(model.displayName)")
        } catch {
            modelErrors[model] = error.localizedDescription
        }
    }

    func copyLastLine() {
        let text = activeText
        guard !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func openScreenRecordingSettings() {
        guard
            let url = URL(
                string:
                    "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
            )
        else { return }
        NSWorkspace.shared.open(url)
    }

    private var didShowPermissionAlert = false

    private func fail(_ error: Error) {
        isRunning = false
        isPreparing = false
        status = "Error"
        lastError = error.localizedDescription
        BenshiLog.error("\(error)")
        overlay?.hide()

        let nsError = error as NSError
        if nsError.code == -3801, !didShowPermissionAlert {
            didShowPermissionAlert = true
            let alert = NSAlert()
            alert.messageText = "Benshi needs Screen Recording access"
            alert.informativeText =
                "Turn on Benshi under System Settings → Privacy & Security → "
                + "Screen & System Audio Recording, then press Start Captions again."
            alert.addButton(withTitle: "Open Settings")
            alert.addButton(withTitle: "Later")
            if alert.runModal() == .alertFirstButtonReturn {
                openScreenRecordingSettings()
            }
        }
    }
}
