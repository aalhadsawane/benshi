import AppKit
import BenshiCore
import SwiftUI

/// The caption bar itself, shared by the live overlay and the settings preview.
struct CaptionBarView: View {
    let lines: [String]
    let level: Float
    let modelName: String
    let style: CaptionStyle
    let metrics: CaptionMetrics
    var inWindowBlur: Bool = false

    var body: some View {
        ZStack {
            background

            VStack(alignment: .leading, spacing: 0) {
                if metrics.showHeader {
                    header
                    Spacer(minLength: 0)
                } else {
                    Spacer(minLength: 0)
                }
                captionBlock
            }
            .padding(.horizontal, metrics.horizontalPadding)
            .padding(.top, metrics.topPadding)
            .padding(.bottom, metrics.bottomPadding)
        }
        .frame(width: metrics.panelWidth, height: metrics.panelHeight, alignment: .leading)
    }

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
        .shadow(color: .black.opacity(0.38), radius: 24, x: 0, y: 10)
    }

    private var header: some View {
        HStack(spacing: 9) {
            LiveWaveform(level: level)
                .frame(width: 42, height: metrics.headerHeight)

            Text("LIVE")
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.44))

            Text("·")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.20))

            Text(modelName)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.30))

            Spacer()

            Text("BENSHI")
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.8)
                .foregroundStyle(.white.opacity(0.30))
        }
        .frame(height: metrics.headerHeight)
    }

    private var captionBlock: some View {
        VStack(alignment: .leading, spacing: metrics.lineSpacing) {
            Spacer(minLength: 0)
            if lines.isEmpty {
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
