import Foundation

public struct ModelLanguage: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String

    public var id: String { code }

    public init(_ code: String, _ name: String) {
        self.code = code
        self.name = name
    }
}

public struct NemotronChunkTier: Identifiable, Hashable, Sendable {
    public let ms: Int
    public let label: String
    public let detail: String

    public var id: Int { ms }

    public init(ms: Int, label: String, detail: String) {
        self.ms = ms
        self.label = label
        self.detail = detail
    }

    public static let all: [NemotronChunkTier] = [
        .init(ms: 560, label: "Fastest", detail: "560 ms chunks · lowest latency"),
        .init(ms: 1_120, label: "Balanced", detail: "1.12 s chunks · good punctuation"),
        .init(ms: 2_240, label: "Accurate", detail: "2.24 s chunks · best accuracy"),
    ]
}

public enum CohereTranscriptMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case verbatim
    case clean

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .verbatim: return "Verbatim"
        case .clean: return "Clean"
        }
    }

    public var detail: String {
        switch self {
        case .verbatim: return "Keeps fillers and false starts"
        case .clean: return "Drops fillers and repetitions"
        }
    }
}

/// Model-specific choices that affect which weights are loaded or how
/// decoding behaves.
public struct EngineOptions: Sendable, Equatable {
    public var languageCode: String = "en-US"
    public var nemotronChunkMs: Int = 1_120
    public var cohereTranscriptMode: CohereTranscriptMode = .verbatim
    /// When false, engines must never fetch missing weights/assets.
    public var allowsDownloads: Bool = true

    public init() {}
}

public enum ASRModel: String, CaseIterable, Identifiable, Sendable, Codable {
    case parakeetEou = "parakeet-eou"
    case nemotronEnglish = "nemotron-en"
    case nemotronMultilingual = "nemotron-multi"
    case cohereNano = "cohere-nano"
    case appleSpeech = "apple-speech"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .parakeetEou: return "Parakeet EOU 120M"
        case .nemotronEnglish: return "Nemotron Streaming 0.6B"
        case .nemotronMultilingual: return "Nemotron Streaming Multilingual 0.6B"
        case .cohereNano: return "Cohere Transcribe 2.0 Nano"
        case .appleSpeech: return "Apple SpeechAnalyzer"
        }
    }

    public var shortName: String {
        switch self {
        case .parakeetEou: return "PARAKEET EOU"
        case .nemotronEnglish: return "NEMOTRON 0.6B"
        case .nemotronMultilingual: return "NEMOTRON MULTI"
        case .cohereNano: return "COHERE NANO"
        case .appleSpeech: return "APPLE SPEECH"
        }
    }

    public var badge: String {
        switch self {
        case .parakeetEou: return "FASTEST"
        case .nemotronEnglish: return "BALANCED"
        case .nemotronMultilingual: return "8 LANGUAGES"
        case .cohereNano: return "ACCURACY"
        case .appleSpeech: return "BUILT-IN"
        }
    }

    public var detail: String {
        switch self {
        case .parakeetEou: return "Lowest latency English streaming, built for live captions."
        case .nemotronEnglish: return "Larger English model, higher accuracy at 560 ms chunks."
        case .nemotronMultilingual: return "Streaming captions in eight languages, all on-device."
        case .cohereNano: return "New 450M model, 14 languages with auto-detection. Rolling accuracy mode."
        case .appleSpeech:
            return "Zero-download Apple speech model. System-managed assets, high accuracy and long-form."
        }
    }

    public var languages: String {
        switch self {
        case .parakeetEou, .nemotronEnglish: return "English"
        case .nemotronMultilingual: return "EN · ES · FR · IT · PT · DE · ZH · JA"
        case .cohereNano: return "14 languages · auto-detect"
        case .appleSpeech: return "30 locales · 10 languages"
        }
    }

    public var latency: String {
        switch self {
        case .parakeetEou: return "160 ms"
        case .nemotronEnglish: return "560 ms"
        case .nemotronMultilingual: return "0.56–2.24 s"
        case .cohereNano: return "~1 s rolling"
        case .appleSpeech: return "streaming"
        }
    }

    public var downloadSize: String {
        switch self {
        case .parakeetEou: return "~210 MB"
        case .nemotronEnglish: return "~600 MB"
        case .nemotronMultilingual: return "~600 MB per variant"
        case .cohereNano: return "~515 MB"
        case .appleSpeech: return "Built-in · 0 MB"
        }
    }

    public var isBuiltIn: Bool {
        self == .appleSpeech
    }

    public var supportsLanguageSelection: Bool {
        self == .nemotronMultilingual || self == .appleSpeech
    }

    public var supportsChunkTiers: Bool {
        self == .nemotronMultilingual
    }

    public var supportsTranscriptMode: Bool {
        self == .cohereNano
    }

    public var isAvailable: Bool { true }

    public var languageOptions: [ModelLanguage] {
        switch self {
        case .parakeetEou, .nemotronEnglish:
            return [ModelLanguage("en-US", "English")]
        case .nemotronMultilingual:
            return [
                ModelLanguage("en-US", "English"),
                ModelLanguage("es-ES", "Spanish"),
                ModelLanguage("fr-FR", "French"),
                ModelLanguage("it-IT", "Italian"),
                ModelLanguage("pt-BR", "Portuguese"),
                ModelLanguage("de-DE", "German"),
                ModelLanguage("zh-CN", "Chinese"),
                ModelLanguage("ja-JP", "Japanese"),
            ]
        case .cohereNano:
            return [
                ModelLanguage("en", "English"),
                ModelLanguage("fr", "French"),
                ModelLanguage("de", "German"),
                ModelLanguage("es", "Spanish"),
                ModelLanguage("it", "Italian"),
                ModelLanguage("pt", "Portuguese"),
                ModelLanguage("nl", "Dutch"),
                ModelLanguage("pl", "Polish"),
                ModelLanguage("el", "Greek"),
                ModelLanguage("ar", "Arabic"),
                ModelLanguage("ja", "Japanese"),
                ModelLanguage("zh", "Chinese"),
                ModelLanguage("vi", "Vietnamese"),
                ModelLanguage("ko", "Korean"),
            ]
        case .appleSpeech:
            return [
                ModelLanguage("en-US", "English (US)"),
                ModelLanguage("en-GB", "English (UK)"),
                ModelLanguage("en-AU", "English (Australia)"),
                ModelLanguage("en-CA", "English (Canada)"),
                ModelLanguage("en-IN", "English (India)"),
                ModelLanguage("en-IE", "English (Ireland)"),
                ModelLanguage("en-NZ", "English (New Zealand)"),
                ModelLanguage("en-SG", "English (Singapore)"),
                ModelLanguage("en-ZA", "English (South Africa)"),
                ModelLanguage("es-ES", "Spanish (Spain)"),
                ModelLanguage("es-MX", "Spanish (Mexico)"),
                ModelLanguage("es-US", "Spanish (US)"),
                ModelLanguage("es-CL", "Spanish (Chile)"),
                ModelLanguage("fr-FR", "French (France)"),
                ModelLanguage("fr-CA", "French (Canada)"),
                ModelLanguage("fr-BE", "French (Belgium)"),
                ModelLanguage("fr-CH", "French (Switzerland)"),
                ModelLanguage("de-DE", "German (Germany)"),
                ModelLanguage("de-AT", "German (Austria)"),
                ModelLanguage("de-CH", "German (Switzerland)"),
                ModelLanguage("it-IT", "Italian (Italy)"),
                ModelLanguage("it-CH", "Italian (Switzerland)"),
                ModelLanguage("pt-BR", "Portuguese (Brazil)"),
                ModelLanguage("pt-PT", "Portuguese (Portugal)"),
                ModelLanguage("ja-JP", "Japanese"),
                ModelLanguage("ko-KR", "Korean"),
                ModelLanguage("zh-CN", "Chinese (Simplified)"),
                ModelLanguage("zh-TW", "Chinese (Taiwan)"),
                ModelLanguage("zh-HK", "Chinese (Hong Kong)"),
                ModelLanguage("yue-CN", "Cantonese"),
            ]
        }
    }
}

public enum ASREngineFactory {
    public static func makeEngine(
        for model: ASRModel,
        options: EngineOptions = EngineOptions()
    ) -> any StreamingEngine {
        switch model {
        case .parakeetEou:
            return ParakeetEngine()
        case .nemotronEnglish:
            return NemotronEngine()
        case .nemotronMultilingual:
            return NemotronMultilingualEngine(
                languageCode: options.languageCode,
                chunkMs: options.nemotronChunkMs
            )
        case .cohereNano:
            return CohereNanoEngine(transcriptMode: options.cohereTranscriptMode)
        case .appleSpeech:
            return AppleSpeechEngine(
                languageCode: options.languageCode,
                allowsDownloads: options.allowsDownloads
            )
        }
    }
}
