import BenshiCore
import Foundation

enum SettingsSection: String, CaseIterable, Identifiable {
    case appearance
    case layout
    case models
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appearance: return "Appearance"
        case .layout: return "Layout"
        case .models: return "Models"
        case .about: return "About"
        }
    }

    var systemImage: String {
        switch self {
        case .appearance: return "textformat"
        case .layout: return "rectangle.inset.filled"
        case .models: return "cpu"
        case .about: return "info.circle"
        }
    }
}

struct ModelOptions: Codable, Equatable {
    var languageCode: String = "en-US"
    var nemotronChunkMs: Int = 1_120
    var cohereTranscriptMode: CohereTranscriptMode = .verbatim
    /// Privacy switch: when false, missing models/assets are never fetched.
    var allowsDownloads: Bool = true

    func engineOptions() -> EngineOptions {
        var options = EngineOptions()
        options.languageCode = languageCode
        options.nemotronChunkMs = nemotronChunkMs
        options.cohereTranscriptMode = cohereTranscriptMode
        options.allowsDownloads = allowsDownloads
        return options
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        languageCode =
            try container.decodeIfPresent(String.self, forKey: .languageCode) ?? "en-US"
        let chunk = try container.decodeIfPresent(Int.self, forKey: .nemotronChunkMs) ?? 1_120
        nemotronChunkMs = [560, 1_120, 2_240].contains(chunk) ? chunk : 1_120
        cohereTranscriptMode =
            try container.decodeIfPresent(CohereTranscriptMode.self, forKey: .cohereTranscriptMode)
            ?? .verbatim
        allowsDownloads =
            try container.decodeIfPresent(Bool.self, forKey: .allowsDownloads) ?? true
    }
}

@MainActor
final class CaptionSettingsStore: ObservableObject {
    @Published var style: CaptionStyle {
        didSet {
            guard style != oldValue else { return }
            save()
        }
    }

    @Published var modelOptions: ModelOptions {
        didSet {
            guard modelOptions != oldValue else { return }
            save()
        }
    }

    @Published var settingsSection: SettingsSection = .appearance

    private let styleKey = "benshi.captionStyle"
    private let optionsKey = "benshi.modelOptions"

    init() {
        if let data = UserDefaults.standard.data(forKey: styleKey),
            let decoded = try? JSONDecoder().decode(CaptionStyle.self, from: data)
        {
            self.style = decoded
        } else {
            self.style = CaptionStyle()
        }

        if let data = UserDefaults.standard.data(forKey: optionsKey),
            let decoded = try? JSONDecoder().decode(ModelOptions.self, from: data)
        {
            self.modelOptions = decoded
        } else {
            self.modelOptions = ModelOptions()
        }

        let arguments = CommandLine.arguments
        if let index = arguments.firstIndex(of: "--section"), index + 1 < arguments.count,
            let section = SettingsSection(rawValue: arguments[index + 1])
        {
            self.settingsSection = section
        }
    }

    func resetAppearance() {
        style = CaptionStyle()
    }

    func resetLayout() {
        var updated = style
        let defaults = CaptionStyle()
        updated.maxLines = defaults.maxLines
        updated.panelWidth = defaults.panelWidth
        updated.position = defaults.position
        updated.screenMargin = defaults.screenMargin
        updated.customCenterX = nil
        updated.customCenterY = nil
        style = updated
    }

    func setPosition(_ position: CaptionPosition) {
        var updated = style
        updated.position = position
        updated.customCenterX = nil
        updated.customCenterY = nil
        style = updated
    }

    func setCustomCenter(_ center: CGPoint) {
        let x = Double(center.x)
        let y = Double(center.y)
        guard style.customCenterX != x || style.customCenterY != y else { return }
        style.customCenterX = x
        style.customCenterY = y
    }

    func clearCustomCenter() {
        guard style.customCenterX != nil || style.customCenterY != nil else { return }
        style.customCenterX = nil
        style.customCenterY = nil
    }

    private func save() {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(style) {
            UserDefaults.standard.set(data, forKey: styleKey)
        }
        if let data = try? encoder.encode(modelOptions) {
            UserDefaults.standard.set(data, forKey: optionsKey)
        }
    }
}
