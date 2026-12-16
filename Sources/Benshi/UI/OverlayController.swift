import AppKit
import BenshiCore
import Combine
import SwiftUI

@MainActor
final class OverlayController {
    private let state: AppState
    private var panel: OverlayPanel?
    private var cancellables = Set<AnyCancellable>()

    init(state: AppState) {
        self.state = state

        state.settings.$style
            .sink { [weak self] _ in
                Task { @MainActor in self?.layout() }
            }
            .store(in: &cancellables)

        state.$isRunning
            .sink { [weak self] _ in
                Task { @MainActor in self?.layout() }
            }
            .store(in: &cancellables)

        state.$isPreparing
            .sink { [weak self] _ in
                Task { @MainActor in self?.layout() }
            }
            .store(in: &cancellables)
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
        let initial = NSRect(x: 0, y: 0, width: 1_024, height: 60)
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
        let active = state.isRunning || state.isPreparing || state.isPreviewMode
        let width = metrics.panelWidth
        let height = active ? metrics.panelHeight : metrics.idleHeight

        let origin = overlayOrigin(style: style, visible: visible, width: width, height: height)
        let frame = NSRect(x: origin.x, y: origin.y, width: width, height: height)
        panel.setFrame(frame, display: true)
        panel.contentView?.frame = NSRect(origin: .zero, size: frame.size)
        panel.invalidateShadow()
    }

    private func overlayOrigin(
        style: CaptionStyle,
        visible: NSRect,
        width: CGFloat,
        height: CGFloat
    ) -> CGPoint {
        if let centerX = style.customCenterX, let centerY = style.customCenterY {
            let candidate = CGPoint(x: centerX - width / 2, y: centerY - height / 2)
            let frame = NSRect(origin: candidate, size: CGSize(width: width, height: height))
            if NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) {
                return candidate
            }
        }

        let x = visible.midX - width / 2
        let margin = CGFloat(style.screenMargin)
        let y: CGFloat
        switch style.position {
        case .bottom:
            y = visible.minY + margin
        case .center:
            y = visible.midY - height / 2
        case .top:
            y = visible.maxY - margin - height
        }
        return CGPoint(x: x, y: y)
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
        hasShadow = true
        collectionBehavior = [
            .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
        ]
        ignoresMouseEvents = false
        hidesOnDeactivate = false
        isMovable = true
        isMovableByWindowBackground = false
        isReleasedWhenClosed = false
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        // isFloatingPanel resets the level, so raise the panel afterwards.
        level = .screenSaver
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

struct OverlayView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var settings: CaptionSettingsStore

    var body: some View {
        let metrics = CaptionMetrics(style: settings.style, screenWidth: state.screenWidth)
        let phase: CaptionBarPhase = state.isPreparing
            ? .preparing
            : (state.isRunning || state.isPreviewMode ? .live : .idle)

        CaptionBarView(
            phase: phase,
            lines: state.captionLines,
            level: state.level,
            modelName: state.selectedModel.shortName,
            style: settings.style,
            metrics: metrics,
            isInteractive: !state.isPreviewMode,
            preparingStatus: state.prepareStatus,
            onToggle: { state.toggle() },
            onClose: { state.closeOverlay() },
            onSettings: { state.openSettings(.appearance) },
            onMoved: { center in settings.setCustomCenter(center) }
        )
    }
}
