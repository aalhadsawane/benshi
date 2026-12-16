import AppKit
import Foundation

/// Turns a cumulative transcript into stable, width-broken caption lines.
/// Lines are filled greedily to `maxWidth` and never re-centred, so the text
/// only ever advances a line at a time — the Apple Live Captions model.
public final class CaptionFormatter {
    public let maxWidth: CGFloat
    public let fontSize: CGFloat
    public let maxLines: Int
    private let font: NSFont

    public init(maxWidth: CGFloat, style: CaptionStyle) {
        self.maxWidth = maxWidth
        self.fontSize = CGFloat(style.fontSize)
        self.maxLines = max(1, style.maxLines)
        self.font = style.nsFont(size: CGFloat(style.fontSize))
    }

    public convenience init(maxWidth: CGFloat, fontSize: CGFloat, maxLines: Int = 2) {
        var style = CaptionStyle()
        style.fontSize = Double(fontSize)
        style.maxLines = maxLines
        self.init(maxWidth: maxWidth, style: style)
    }

    /// Returns at most `maxLines` lines, oldest first. The last line is the
    /// in-progress one.
    public func lines(for transcript: String, includeTrailingPartial: Bool = false) -> [String] {
        let text = Self.stabilized(transcript, includeTrailingPartial: includeTrailingPartial)
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }

        var all: [String] = []
        var current = ""

        for word in words {
            let candidate = current.isEmpty ? word : current + " " + word
            if width(of: candidate) <= maxWidth {
                current = candidate
                continue
            }

            if !current.isEmpty {
                all.append(current)
                current = ""
            }

            if width(of: word) <= maxWidth {
                current = word
                continue
            }

            // A single "word" wider than the panel (CJK text without spaces, or
            // a very long token). Break it at character boundaries.
            for character in word {
                let next = current + String(character)
                if width(of: next) <= maxWidth || current.isEmpty {
                    current = next
                } else {
                    all.append(current)
                    current = String(character)
                }
            }
        }
        if !current.isEmpty { all.append(current) }

        return Array(all.suffix(maxLines))
    }

    public func width(of text: String) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: font]).width
    }

    /// A partial transcript usually ends mid-word. Hold that last token back
    /// so the visible line does not twitch while the word is still growing.
    /// The script-free CJK case has no spaces to split on, so it is shown as
    /// it arrives. `includeTrailingPartial` is used for final results.
    private static func stabilized(_ transcript: String, includeTrailingPartial: Bool) -> String {
        var text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !includeTrailingPartial else { return text }
        guard !containsCJK(text) else { return text }
        guard let last = text.last else { return text }
        if last.isWhitespace || ".!?,;:…\"')]".contains(last) { return text }
        if let space = text.lastIndex(where: { $0.isWhitespace }) {
            text = String(text[..<space])
        } else {
            text = ""
        }
        return text
    }

    private static func containsCJK(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xAC00...0xD7AF,
                0xF900...0xFAFF:
                return true
            default:
                return false
            }
        }
    }
}
