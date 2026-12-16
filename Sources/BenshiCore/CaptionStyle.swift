import AppKit
import Foundation
import SwiftUI

public enum CaptionFontDesign: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case rounded
    case serif
    case monospaced

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .system: return "System"
        case .rounded: return "Rounded"
        case .serif: return "Serif"
        case .monospaced: return "Mono"
        }
    }

    public var swiftUIDesign: Font.Design {
        switch self {
        case .system: return .default
        case .rounded: return .rounded
        case .serif: return .serif
        case .monospaced: return .monospaced
        }
    }

    var nsDesign: NSFontDescriptor.SystemDesign? {
        switch self {
        case .system: return nil
        case .rounded: return .rounded
        case .serif: return .serif
        case .monospaced: return .monospaced
        }
    }
}

public enum CaptionFontWeight: String, Codable, CaseIterable, Identifiable, Sendable {
    case regular
    case medium
    case semibold
    case bold

    public var id: String { rawValue }

    public var label: String {
        rawValue.capitalized
    }

    public var nsWeight: NSFont.Weight {
        switch self {
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        }
    }

    public var swiftUIWeight: Font.Weight {
        switch self {
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        }
    }
}

public enum CaptionPosition: String, Codable, CaseIterable, Identifiable, Sendable {
    case bottom
    case center
    case top

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .bottom: return "Bottom"
        case .center: return "Center"
        case .top: return "Top"
        }
    }

    public var systemImage: String {
        switch self {
        case .bottom: return "rectangle.bottomthird.inset.filled"
        case .center: return "rectangle.center.inset.filled"
        case .top: return "rectangle.topthird.inset.filled"
        }
    }
}

public struct CaptionColor: Codable, Equatable, Sendable {
    public var r: Double
    public var g: Double
    public var b: Double
    public var a: Double

    public init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(nsColor: NSColor) {
        let converted = nsColor.usingColorSpace(.sRGB) ?? nsColor
        self.r = Double(converted.redComponent)
        self.g = Double(converted.greenComponent)
        self.b = Double(converted.blueComponent)
        self.a = Double(converted.alphaComponent)
    }

    public init(color: Color) {
        self.init(nsColor: NSColor(color))
    }

    public var color: Color {
        Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    public var nsColor: NSColor {
        NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }

    public static let white = CaptionColor(r: 1, g: 1, b: 1)
    public static let warmWhite = CaptionColor(r: 1.0, g: 0.955, b: 0.88)
    public static let softYellow = CaptionColor(r: 1.0, g: 0.90, b: 0.42)
    public static let mint = CaptionColor(r: 0.64, g: 1.0, b: 0.83)
    public static let sky = CaptionColor(r: 0.66, g: 0.87, b: 1.0)
    public static let softPink = CaptionColor(r: 1.0, g: 0.72, b: 0.80)

    public static let presets: [(name: String, color: CaptionColor)] = [
        ("White", .white),
        ("Warm", .warmWhite),
        ("Yellow", .softYellow),
        ("Mint", .mint),
        ("Sky", .sky),
        ("Pink", .softPink),
    ]
}

/// Everything about how the caption bar looks and sits on screen.
public struct CaptionStyle: Codable, Equatable, Sendable {
    public var fontSize: Double = 36
    public var fontDesign: CaptionFontDesign = .system
    public var fontWeight: CaptionFontWeight = .medium
    public var maxLines: Int = 2
    public var panelWidth: Double = 1_024
    public var cornerRadius: Double = 22
    public var tintOpacity: Double = 0.20
    public var textColor: CaptionColor = .white
    public var showHeader: Bool = true
    public var position: CaptionPosition = .bottom
    public var screenMargin: Double = 48
    /// Center of the floating bar in screen coordinates once the user has
    /// dragged it. When nil, the preset position/margin is used.
    public var customCenterX: Double?
    public var customCenterY: Double?

    public var hasCustomCenter: Bool {
        customCenterX != nil && customCenterY != nil
    }

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case fontSize, fontDesign, fontWeight, maxLines, panelWidth, cornerRadius
        case tintOpacity, textColor, showHeader, position, screenMargin
        case customCenterX, customCenterY
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = CaptionStyle()
        fontSize = try container.decodeIfPresent(Double.self, forKey: .fontSize) ?? defaults.fontSize
        fontDesign =
            try container.decodeIfPresent(CaptionFontDesign.self, forKey: .fontDesign)
            ?? defaults.fontDesign
        fontWeight =
            try container.decodeIfPresent(CaptionFontWeight.self, forKey: .fontWeight)
            ?? defaults.fontWeight
        maxLines = try container.decodeIfPresent(Int.self, forKey: .maxLines) ?? defaults.maxLines
        panelWidth =
            try container.decodeIfPresent(Double.self, forKey: .panelWidth) ?? defaults.panelWidth
        cornerRadius =
            try container.decodeIfPresent(Double.self, forKey: .cornerRadius)
            ?? defaults.cornerRadius
        tintOpacity =
            try container.decodeIfPresent(Double.self, forKey: .tintOpacity) ?? defaults.tintOpacity
        textColor =
            try container.decodeIfPresent(CaptionColor.self, forKey: .textColor) ?? defaults.textColor
        showHeader =
            try container.decodeIfPresent(Bool.self, forKey: .showHeader) ?? defaults.showHeader
        position =
            try container.decodeIfPresent(CaptionPosition.self, forKey: .position) ?? defaults.position
        screenMargin =
            try container.decodeIfPresent(Double.self, forKey: .screenMargin)
            ?? defaults.screenMargin
        customCenterX = try container.decodeIfPresent(Double.self, forKey: .customCenterX)
        customCenterY = try container.decodeIfPresent(Double.self, forKey: .customCenterY)
    }

    /// Font used both for measuring line breaks and rendering the caption.
    public func nsFont(size: CGFloat? = nil) -> NSFont {
        let pointSize = CGFloat(size ?? fontSize)
        let base = NSFont.systemFont(ofSize: pointSize, weight: fontWeight.nsWeight)
        guard let design = fontDesign.nsDesign else { return base }
        let descriptor = base.fontDescriptor.withDesign(design) ?? base.fontDescriptor
        return NSFont(descriptor: descriptor, size: pointSize) ?? base
    }
}
