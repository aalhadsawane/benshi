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

    public init() {}
}

public enum ASRModel: String, CaseIterable, Identifiable, Sendable, Codable {
    case parakeetEou = "parakeet-eou"
    case nemotronEnglish = "nemotron-en"
    case nemotronMultilingual = "nemotron-multi"
    case cohereNano = "cohere-nano"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .parakeetEou: return "Parakeet EOU 120M"
        case .nemotronEnglish: return "Nemotron Streaming 0.6B"
        case .nemotronMultilingual: return "Nemotron Streaming Multilingual 0.6B"
        case .cohereNano: return "Cohere Transcribe 2.0 Nano"
        }
    }

    public var shortName: String {
        switch self {
        case .parakeetEou: return "PARAKEET EOU"
        case .nemotronEnglish: return "NEMOTRON 0.6B"
        case .nemotronMultilingual: return "NEMOTRON MULTI"
        case .cohereNano: return "COHERE NANO"
        }
    }

    public var badge: String {
        switch self {
        case .parakeetEou: return "FASTEST"
        case .nemotronEnglish: return "BALANCED"
        case .nemotronMultilingual: return "8 LANGUAGES"
        case .cohereNano: return "ACCURACY"
        }
    }

    public var detail: String {
        switch self {
        case .parakeetEou: return "Lowest latency English streaming, built for live captions."
        case .nemotronEnglish: return "Larger English model, higher accuracy at 560 ms chunks."
        case .nemotronMultilingual: return "Streaming captions in eight languages, all on-device."
        case .cohereNano: return "New 450M model, 14 languages with auto-detection. Rolling accuracy mode."
        }
    }

    public var languages: String {
        switch self {
        case .parakeetEou, .nemotronEnglish: return "English"
        case .nemotronMultilingual: return "EN · ES · FR · IT · PT · DE · ZH · JA"
        case .cohereNano: return "14 languages · auto-detect"
        }
    }

    public var latency: String {
        switch self {
        case .parakeetEou: return "160 ms"
        case .nemotronEnglish: return "560 ms"
        case .nemotronMultilingual: return "0.56–2.24 s"
        case .cohereNano: return "~1 s rolling"
        }
    }

    public var downloadSize: String {
        switch self {
        case .parakeetEou: return "~210 MB"
        case .nemotronEnglish: return "~600 MB"
        case .nemotronMultilingual: return "~600 MB per variant"
        case .cohereNano: return "~515 MB"
        }
    }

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
        }
    }

    public var supportsLanguageSelection: Bool {
        self == .nemotronMultilingual
    }

    public var supportsChunkTiers: Bool {
        self == .nemotronMultilingual
    }

    public var supportsTranscriptMode: Bool {
        self == .cohereNano
    }

    public var isAvailable: Bool { true }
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
        }
    }
}
