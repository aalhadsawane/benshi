import AppKit
import BenshiCore
import SwiftUI

enum CaptionBarPhase {
    case idle
    case preparing
    case live

    var isActive: Bool { self != .idle }
}

/// The floating caption bar: controls + captions in one interactive window.
/// Shared by the live overlay and the settings preview.
struct CaptionBarView: View {
    let phase: CaptionBarPhase
    let lines: [String]
    let level: Float
    let modelName: String
    let style: CaptionStyle
    let metrics: CaptionMetrics
    var inWindowBlur: Bool = false
    var isInteractive: Bool = true
    var preparingStatus: String = ""
    var onToggle: (() -> Void)?
    var onClose: (() -> Void)?
    var onSettings: (() -> Void)?
    var onMoved: ((CGPoint) -> Void)?

    var body: some View {
        ZStack(alignment: .topLeading) {
            background

            if phase.isActive {
                VStack(alignment: .leading, spacing: 0) {
                    chromeRow
                        .padding(.horizontal, metrics.chromeHorizontalPadding)
                        .padding(.top, metrics.topPadding)

                    captionBlock
                        .padding(.horizontal, metrics.horizontalPadding)
                        .padding(.top, metrics.captionGap)
                        .padding(.bottom, metrics.bottomPadding)
                }
            } else {
                chromeRow
                    .padding(.horizontal, metrics.chromeHorizontalPadding)
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(
            width: metrics.panelWidth,
            height: phase.isActive ? metrics.panelHeight : metrics.idleHeight,
            alignment: .topLeading
        )
    }

    // MARK: - Background

    private var background: some View {
        ZStack {
            VisualEffectBackground(
                cornerRadius: metrics.cornerRadius,
                blendingMode: inWindowBlur ? .withinWindow : .behindWindow
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Color.black.opacity(style.tintOpacity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }

    // MARK: - Control header

    private var chromeRow: some View {
        HStack(spacing: 7) {
            if style.showHeader {
                brandStatus
            }

            Spacer(minLength: 8)

            controls
        }
        .frame(height: metrics.chromeHeight)
    }

    /// A labeled, always-visible move control on the right side of the bar.
    /// The transparent NSView overlay underneath handles the actual window
    /// drag, so this works on the first click even when Benshi isn't active.
    private var dragHandle: some View {
        HStack(spacing: 4) {
            Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                .font(.system(size: 9.5, weight: .bold))
            Text("Move")
                .font(.system(size: 10.5, weight: .semibold))
        }
        .foregroundStyle(.white.opacity(isInteractive ? 0.84 : 0.32))
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(.white.opacity(isInteractive ? 0.13 : 0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(.white.opacity(isInteractive ? 0.16 : 0.05), lineWidth: 0.5)
        )
        .overlay(
            DragHandleView(isEnabled: isInteractive, onMoved: onMoved)
        )
        .help("Drag to move the captions bar")
        .accessibilityLabel("Move captions bar")
    }

    @ViewBuilder
    private var brandStatus: some View {
        switch phase {
        case .live:
            LiveWaveform(level: level)
                .frame(width: 30, height: 12)
            brandLabel("LIVE CAPTIONS", opacity: 0.46)
            brandDot
            brandLabel(modelName, opacity: 0.30)

        case .preparing:
            brandLabel("LIVE CAPTIONS", opacity: 0.46)
            brandDot
            brandLabel(modelName, opacity: 0.30)

        case .idle:
            Image(systemName: "captions.bubble.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.40))
            brandLabel("LIVE CAPTIONS", opacity: 0.46)
            brandDot
            brandLabel("Off", opacity: 0.28)
        }
    }

    private func brandLabel(_ text: String, opacity: Double) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .tracking(1.35)
            .foregroundStyle(.white.opacity(opacity))
            .lineLimit(1)
    }

    private var brandDot: some View {
        Text("·")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white.opacity(0.18))
    }

    private var controls: some View {
        HStack(spacing: 6) {
            primaryButton

            dragHandle

            iconButton("slider.horizontal.3", help: "Customize appearance and models") {
                onSettings?()
            }

            iconButton("xmark", help: "Close the captions bar") {
                onClose?()
            }
            .disabled(phase == .preparing)
        }
        .allowsHitTesting(isInteractive)
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch phase {
        case .live:
            slimButton(title: "Stop", systemImage: "stop.fill", prominent: false) {
                onToggle?()
            }
            .help("Stop captions")
        case .idle:
            slimButton(title: "Start", systemImage: "play.fill", prominent: true) {
                onToggle?()
            }
            .help("Start captions")
        case .preparing:
            HStack(spacing: 5) {
                ProgressView()
                    .controlSize(.mini)
                    .scaleEffect(0.65)
                    .frame(width: 10, height: 10)
                Text("Preparing…")
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(.white.opacity(0.62))
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(.white.opacity(0.08))
            )
        }
    }

    private func slimButton(
        title: String,
        systemImage: String,
        prominent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 8.5, weight: .bold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(prominent ? Color.accentColor.opacity(0.88) : Color.white.opacity(0.12))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func iconButton(
        _ systemName: String,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.62))
                .frame(width: 24, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(.white.opacity(0.07))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }

    // MARK: - Captions

    private var captionBlock: some View {
        VStack(alignment: .leading, spacing: metrics.lineSpacing) {
            Spacer(minLength: 0)

            if phase == .preparing {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.8)
                    Text(preparingStatus.isEmpty ? "Preparing model…" : preparingStatus)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else if lines.isEmpty {
                Text("Listening…")
                    .font(
                        .system(
                            size: max(13, metrics.fontSize * 0.42),
                            weight: .medium
                        )
                    )
                    .foregroundStyle(style.textColor.color.opacity(0.42))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(
                            .system(
                                size: metrics.fontSize,
                                weight: style.fontWeight.swiftUIWeight,
                                design: style.fontDesign.swiftUIDesign
                            )
                        )
                        .foregroundStyle(style.textColor.color)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .shadow(color: .black.opacity(0.22), radius: 1, x: 0, y: 1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: metrics.textBlockHeight, alignment: .bottomLeading)
    }
}

// MARK: - Dragging

final class DragHandleNSView: NSView {
    var isEnabled = true
    var onMoved: ((CGPoint) -> Void)?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        isEnabled ? super.hitTest(point) : nil
    }

    override func resetCursorRects() {
        guard isEnabled else { return }
        addCursorRect(bounds, cursor: .openHand)
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled, let window else { return }
        window.performDrag(with: event)
        onMoved?(CGPoint(x: window.frame.midX, y: window.frame.midY))
    }
}

struct DragHandleView: NSViewRepresentable {
    var isEnabled: Bool = true
    var onMoved: ((CGPoint) -> Void)?

    func makeNSView(context: Context) -> DragHandleNSView {
        let view = DragHandleNSView()
        view.isEnabled = isEnabled
        view.onMoved = onMoved
        return view
    }

    func updateNSView(_ view: DragHandleNSView, context: Context) {
        view.isEnabled = isEnabled
        view.onMoved = onMoved
        view.window?.invalidateCursorRects(for: view)
    }
}

// MARK: - Supporting views

struct VisualEffectBackground: NSViewRepresentable {
    let cornerRadius: CGFloat
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = false
        view.wantsLayer = true
        view.layer?.cornerRadius = cornerRadius
        view.layer?.masksToBounds = true
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = .hudWindow
        view.blendingMode = blendingMode
        view.state = .active
        view.layer?.cornerRadius = cornerRadius
    }
}

struct LiveWaveform: View {
    let level: Float

    private let weights: [CGFloat] = [0.35, 0.60, 0.95, 0.55, 0.80, 0.45, 0.65]

    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(weights.indices, id: \.self) { index in
                Capsule(style: .continuous)
                    .fill(.white.opacity(0.48))
                    .frame(width: 2, height: height(for: index))
            }
        }
        .animation(.easeOut(duration: 0.12), value: level)
    }

    private func height(for index: Int) -> CGFloat {
        let normalized = CGFloat(min(1, max(0, level * 9)))
        return 2 + normalized * 9 * weights[index]
    }
}
