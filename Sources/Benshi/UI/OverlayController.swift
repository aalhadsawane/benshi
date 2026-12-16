import AppKit
import BenshiCore
import Combine
import SwiftUI

@MainActor
final class OverlayController {
    private let state: AppState
    private var panel: OverlayPanel?
    private var cancellable: AnyCancellable?
    private let shadowPadding: CGFloat = 40

    init(state: AppState) {
        self.state = state
        self.cancellable = state.settings.$style
            .sink { [weak self] _ in
                Task { @MainActor in self?.layout() }
            }
    }

    func show() {
        if panel == nil {
            build()
        }
        layout()
        panel?.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    private func build() {
        let initial = NSRect(x: 0, y: 0, width: 640, height: 240)
        let panel = OverlayPanel(contentRect: initial)
        let hosting = NSHostingView(
            rootView: OverlayView()
                .environmentObject(state)
                .environmentObject(state.settings)
        )
        panel.contentView = hosting
        self.panel = panel
        layout()
    }

    private func layout() {
        guard let panel else { return }

        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1_440, height: 900)
        let style = state.settings.style
        let metrics = CaptionMetrics(style: style, screenWidth: visible.width)
        let frameWidth = metrics.panelWidth + shadowPadding * 2
        let frameHeight = metrics.panelHeight + shadowPadding * 2
        let x = visible.midX - frameWidth / 2
        let margin = CGFloat(style.screenMargin)
        let y: CGFloat

        switch style.position {
        case .bottom:
            y = visible.minY + margin - shadowPadding
        case .center:
            y = visible.midY - frameHeight / 2
        case .top:
            y = visible.maxY - margin + shadowPadding - frameHeight
        }

        let frame = NSRect(x: x, y: y, width: frameWidth, height: frameHeight)
        panel.setFrame(frame, display: true)
        panel.contentView?.frame = NSRect(origin: .zero, size: frame.size)
    }
}

final class OverlayPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        appearance = NSAppearance(named: .darkAqua)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .screenSaver
        collectionBehavior = [
            .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
        ]
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

struct OverlayView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var settings: CaptionSettingsStore

    var body: some View {
        let metrics = CaptionMetrics(style: settings.style, screenWidth: state.screenWidth)
        CaptionBarView(
            lines: state.captionLines,
            level: state.level,
            modelName: state.selectedModel.shortName,
            style: settings.style,
            metrics: metrics
        )
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
