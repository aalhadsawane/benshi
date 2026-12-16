import AppKit
import Foundation

/// Layout constants for the caption bar, derived from the user's style.
/// The formatter and the SwiftUI view both read these so measured line breaks
/// match what is rendered.
public struct CaptionMetrics: Sendable {
    public let panelWidth: CGFloat
    /// Height of the full bar with captions visible.
    public let panelHeight: CGFloat
    /// Compact height of the idle control bar (captions off).
    public let idleHeight: CGFloat
    public let textWidth: CGFloat
    public let lineTextWidth: CGFloat
    public let horizontalPadding: CGFloat
    public let chromeHorizontalPadding: CGFloat
    public let fontSize: CGFloat
    public let lineHeight: CGFloat
    public let lineSpacing: CGFloat
    public let maxLines: Int
    public let cornerRadius: CGFloat
    public let showHeader: Bool
    public let chromeHeight: CGFloat
    public let topPadding: CGFloat
    public let bottomPadding: CGFloat
    public let captionGap: CGFloat

    public var textBlockHeight: CGFloat {
        lineHeight * CGFloat(maxLines) + lineSpacing * CGFloat(maxLines - 1)
    }

    public init(style: CaptionStyle, screenWidth: CGFloat) {
        let maxPanelWidth = max(520, screenWidth - 80)
        let panelWidth = min(max(CGFloat(style.panelWidth), 520), maxPanelWidth)
        let horizontalPadding: CGFloat = 32
        let chromeHorizontalPadding: CGFloat = 16
        let fontSize = CGFloat(style.fontSize)
        let lineSpacing: CGFloat = 7
        let font = style.nsFont(size: fontSize)
        let lineHeight = ceil(font.ascender - font.descender + font.leading)
        let maxLines = max(1, style.maxLines)
        let chromeHeight: CGFloat = 26
        let topPadding: CGFloat = 10
        let bottomPadding: CGFloat = 20
        let captionGap: CGFloat = style.showHeader ? 10 : 6
        let textBlockHeight = lineHeight * CGFloat(maxLines) + lineSpacing * CGFloat(maxLines - 1)
        let panelHeight = topPadding + chromeHeight + captionGap + textBlockHeight + bottomPadding
        let idleHeight = chromeHeight + 20
        let textWidth = panelWidth - horizontalPadding * 2
        // A small inset absorbs the difference between Core Text measurement
        // and SwiftUI's rendering.
        let lineTextWidth = textWidth - 20

        self.panelWidth = panelWidth
        self.panelHeight = panelHeight
        self.idleHeight = idleHeight
        self.textWidth = textWidth
        self.lineTextWidth = lineTextWidth
        self.horizontalPadding = horizontalPadding
        self.chromeHorizontalPadding = chromeHorizontalPadding
        self.fontSize = fontSize
        self.lineHeight = lineHeight
        self.lineSpacing = lineSpacing
        self.maxLines = maxLines
        self.cornerRadius = CGFloat(style.cornerRadius)
        self.showHeader = style.showHeader
        self.chromeHeight = chromeHeight
        self.topPadding = topPadding
        self.bottomPadding = bottomPadding
        self.captionGap = captionGap
    }
}
