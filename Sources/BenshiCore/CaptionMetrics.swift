import AppKit
import Foundation

/// Layout constants for the caption bar, derived from the user's style.
/// The formatter and the SwiftUI view both read these so measured line breaks
/// match what is rendered.
public struct CaptionMetrics: Sendable {
    public let panelWidth: CGFloat
    public let panelHeight: CGFloat
    public let textWidth: CGFloat
    public let lineTextWidth: CGFloat
    public let horizontalPadding: CGFloat
    public let fontSize: CGFloat
    public let lineHeight: CGFloat
    public let lineSpacing: CGFloat
    public let maxLines: Int
    public let cornerRadius: CGFloat
    public let showHeader: Bool
    public let headerHeight: CGFloat
    public let topPadding: CGFloat
    public let bottomPadding: CGFloat
    public let headerGap: CGFloat

    public var textBlockHeight: CGFloat {
        lineHeight * CGFloat(maxLines) + lineSpacing * CGFloat(maxLines - 1)
    }

    public init(style: CaptionStyle, screenWidth: CGFloat) {
        let maxPanelWidth = max(480, screenWidth - 80)
        let panelWidth = min(max(CGFloat(style.panelWidth), 480), maxPanelWidth)
        let horizontalPadding: CGFloat = 32
        let fontSize = CGFloat(style.fontSize)
        let lineSpacing: CGFloat = 7
        let font = style.nsFont(size: fontSize)
        let lineHeight = ceil(font.ascender - font.descender + font.leading)
        let showHeader = style.showHeader
        let headerHeight: CGFloat = showHeader ? 12 : 0
        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 24
        let headerGap: CGFloat = showHeader ? 14 : 0
        let maxLines = max(1, style.maxLines)
        let textBlockHeight = lineHeight * CGFloat(maxLines) + lineSpacing * CGFloat(maxLines - 1)
        let panelHeight = topPadding + headerHeight + headerGap + textBlockHeight + bottomPadding
        let textWidth = panelWidth - horizontalPadding * 2
        // A small inset absorbs the difference between Core Text measurement
        // and SwiftUI's rendering.
        let lineTextWidth = textWidth - 20

        self.panelWidth = panelWidth
        self.panelHeight = panelHeight
        self.textWidth = textWidth
        self.lineTextWidth = lineTextWidth
        self.horizontalPadding = horizontalPadding
        self.fontSize = fontSize
        self.lineHeight = lineHeight
        self.lineSpacing = lineSpacing
        self.maxLines = maxLines
        self.cornerRadius = CGFloat(style.cornerRadius)
        self.showHeader = showHeader
        self.headerHeight = headerHeight
        self.topPadding = topPadding
        self.bottomPadding = bottomPadding
        self.headerGap = headerGap
    }
}
