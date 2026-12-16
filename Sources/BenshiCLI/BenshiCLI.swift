import BenshiCore
import Foundation

@main
struct BenshiCLI {
    static func main() async {
        let arguments = CommandLine.arguments

        if arguments.count >= 2, arguments[1] == "format" {
            runFormat()
            return
        }

        if arguments.count >= 2, arguments[1] == "models" {
            runModelsList()
            return
        }

        if arguments.count >= 3, arguments[1] == "nemotron" {
            await runTranscription(
                url: URL(fileURLWithPath: arguments[2]),
                engine: NemotronEngine(),
                label: "Nemotron 0.6B"
            )
            return
        }

        if arguments.count >= 4, arguments[1] == "nemotron-multi" {
            let language = arguments[2]
            let url = URL(fileURLWithPath: arguments[3])
            let chunkMs = arguments.count >= 5 ? (Int(arguments[4]) ?? 1_120) : 1_120
            await runTranscription(
                url: url,
                engine: NemotronMultilingualEngine(languageCode: language, chunkMs: chunkMs),
                label: "Nemotron Multilingual (\(language), \(chunkMs)ms)"
            )
            return
        }

        if arguments.count >= 3, arguments[1] == "cohere" {
            await runPacedCohere(url: URL(fileURLWithPath: arguments[2]))
            return
        }

        if arguments.count >= 3, arguments[1] == "apple" {
            let language = arguments.count >= 4 ? arguments[3] : "en-US"
            await runTranscription(
                url: URL(fileURLWithPath: arguments[2]),
                engine: AppleSpeechEngine(languageCode: language),
                label: "Apple SpeechAnalyzer (\(language))"
            )
            return
        }

        if arguments.count >= 3, arguments[1] == "cohere-batch" {
            await runCohereBatch(url: URL(fileURLWithPath: arguments[2]))
            return
        }

        guard arguments.count >= 3, arguments[1] == "transcribe" else {
            print("usage: benshi-cli transcribe <audio-file>")
            print("       benshi-cli nemotron <audio-file>")
            print("       benshi-cli nemotron-multi <language-code> <audio-file> [chunk-ms]")
            print("       benshi-cli cohere <audio-file>          (rolling engine, real-time paced)")
            print("       benshi-cli cohere-batch <audio-file>    (one-shot 35 s window)")
            print("       benshi-cli apple <audio-file> [locale]  (built-in Apple SpeechAnalyzer)")
            print("       benshi-cli models")
            print("       benshi-cli format")
            exit(1)
        }

        await runTranscription(
            url: URL(fileURLWithPath: arguments[2]),
            engine: ParakeetEngine(),
            label: "Parakeet EOU"
        )
    }

    private static func runModelsList() {
        for model in ASRModel.allCases {
            let info = ModelStorage.info(for: model)
            let size = info.installed ? info.formattedSize : "not installed"
            print("\(model.rawValue.padding(toLength: 16, withPad: " ", startingAt: 0)) \(info.installed ? "installed" : "missing")  \(size)  \(model.displayName)")
        }
    }

    private static func loadSamples(url: URL) throws -> [Float] {
        try AudioFileLoader.load16kMono(url: url)
    }

    private static func runTranscription(
        url: URL,
        engine: any StreamingEngine,
        label: String
    ) async {
        do {
            let samples = try loadSamples(url: url)
            let duration = Double(samples.count) / 16_000
            print(String(format: "Loaded %.1fs of audio", duration))
            print("Engine: \(label)")

            await engine.setHandlers(
                partial: { text in
                    print("PARTIAL: \(text)")
                },
                final: { text in
                    print("FINAL:   \(text)")
                },
                timing: { milliseconds in
                    print(String(format: "         (%.0f ms)", milliseconds))
                }
            )

            try await engine.prepare(status: { message in
                print("STATUS: \(message)")
            })
            print("Model ready. Transcribing…")

            let chunkSize = 2_560  // 160 ms at 16 kHz
            let start = Date()
            var offset = 0
            while offset < samples.count {
                let end = min(offset + chunkSize, samples.count)
                await engine.feed(Array(samples[offset..<end]))
                offset = end
            }
            await engine.finish()

            let elapsed = Date().timeIntervalSince(start)
            print(
                String(
                    format: "Done: %.2fs audio in %.2fs (%.1fx realtime)",
                    duration,
                    elapsed,
                    duration / max(elapsed, 0.001)
                )
            )
        } catch {
            print("error: \(error.localizedDescription)")
            exit(1)
        }
    }

    private static func runCohereBatch(url: URL) async {
        do {
            let samples = try loadSamples(url: url)
            let duration = Double(samples.count) / 16_000
            print(String(format: "Loaded %.1fs of audio; engine: Cohere Nano (batch)", duration))
            let start = Date()
            let text = try await CohereBatch.transcribe(
                samples: samples,
                mode: .verbatim,
                onStatus: { update in
                    print("STATUS: \(update.message)")
                }
            )
            let elapsed = Date().timeIntervalSince(start)
            print("TRANSCRIPT: \(text)")
            print(String(format: "Done: %.2fs audio in %.2fs", duration, elapsed))
        } catch {
            print("error: \(error.localizedDescription)")
            exit(1)
        }
    }

    private static func runPacedCohere(url: URL) async {
        do {
            let samples = try loadSamples(url: url)
            let duration = Double(samples.count) / 16_000
            print(String(format: "Loaded %.1fs of audio; engine: Cohere Nano (rolling)", duration))

            let engine = CohereNanoEngine(transcriptMode: .verbatim)
            await engine.setHandlers(
                partial: { text in
                    print("PARTIAL: \(text)")
                },
                final: { text in
                    print("FINAL:   \(text)")
                },
                timing: { milliseconds in
                    print(String(format: "         (%.0f ms)", milliseconds))
                }
            )
            try await engine.prepare(status: { message in
                print("STATUS: \(message)")
            })

            let chunkSize = 2_560  // 160 ms at 16 kHz
            let start = Date()
            var offset = 0
            while offset < samples.count {
                let end = min(offset + chunkSize, samples.count)
                await engine.feed(Array(samples[offset..<end]))
                offset = end
                // Pace at real time so the rolling window behaves like live audio.
                try? await Task.sleep(for: .milliseconds(160))
            }
            await engine.finish()
            let elapsed = Date().timeIntervalSince(start)
            print(String(format: "Done: %.2fs audio in %.2fs", duration, elapsed))
        } catch {
            print("error: \(error.localizedDescription)")
            exit(1)
        }
    }

    private static func runFormat() {
        let style = CaptionStyle()
        let metrics = CaptionMetrics(style: style, screenWidth: 1_440)
        let formatter = CaptionFormatter(maxWidth: metrics.lineTextWidth, style: style)

        print(
            String(
                format: "panel=%.0f×%.0f textWidth=%.0f font=%.0f lineHeight=%.0f lines=%d",
                metrics.panelWidth,
                metrics.panelHeight,
                metrics.textWidth,
                metrics.fontSize,
                metrics.lineHeight,
                metrics.maxLines
            )
        )

        let samples = [
            "Season and sprinkle with toasted pumpkin seeds mixed together by hand.",
            "You put your name in the goblet he's going to be feeling really stupid",
            "The quick brown fox jumps over the lazy dog. Benshi turns anything on your Mac into live subtitles. This is a test of the streaming speech recognition engine.",
            "Hello there, this is a longer sentence without any punctuation that should still wrap cleanly across two lines of the caption bar",
        ]

        for sample in samples {
            print("\nINPUT: \(sample)")
            let lines = formatter.lines(for: sample, includeTrailingPartial: true)
            for line in lines {
                print(String(format: "  [%5.1f px] %@", formatter.width(of: line), line))
            }
        }

        var three = CaptionStyle()
        three.maxLines = 3
        three.fontSize = 28
        three.fontDesign = .rounded
        let threeMetrics = CaptionMetrics(style: three, screenWidth: 1_440)
        let threeFormatter = CaptionFormatter(maxWidth: threeMetrics.lineTextWidth, style: three)
        print("\n3-LINE / 28pt ROUNDED:")
        for line in threeFormatter.lines(
            for: "The quick brown fox jumps over the lazy dog. Benshi turns anything your Mac plays into live subtitles, fully on-device.",
            includeTrailingPartial: true
        ) {
            print(String(format: "  [%5.1f px] %@", threeFormatter.width(of: line), line))
        }

        print("\nJAPANESE (char-wrap, 3 lines):")
        for line in threeFormatter.lines(
            for: "こんにちは。これは日本語の字幕のテストです。音声はすべてこのMacの中で処理されます。",
            includeTrailingPartial: true
        ) {
            print(String(format: "  [%5.1f px] %@", threeFormatter.width(of: line), line))
        }
    }
}
