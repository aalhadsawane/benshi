import AppKit
import BenshiCore
import SwiftUI

struct MenuView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var settings: CaptionSettingsStore

    private var modelBinding: Binding<ASRModel> {
        Binding(
            get: { state.selectedModel },
            set: { state.selectModel($0) }
        )
    }

    private var linesBinding: Binding<Int> {
        Binding(
            get: { settings.style.maxLines },
            set: { settings.style.maxLines = $0 }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            status
            if state.isRunning {
                liveSection
            }
            if let error = state.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(3)
            }

            Divider()
            modelSection
            Divider()
            quickStyleSection
            Divider()
            controls
            Divider()
            quit
        }
        .padding(16)
        .frame(width: 380)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "captions.bubble.fill")
            Text("Benshi")
                .font(.headline)
            Spacer()
            Circle()
                .fill(state.isRunning ? Color.green : Color.secondary.opacity(0.5))
                .frame(width: 8, height: 8)
        }
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(state.status)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)

            if state.isPreparing {
                ProgressView()
                    .progressViewStyle(.linear)
                    .controlSize(.small)
            }
        }
    }

    private var liveSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            LevelMeter(level: state.level)

            if state.captionLines.isEmpty {
                Text("Listening…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(state.captionLines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.callout)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if state.asrMs > 0 {
                Text(String(format: "ASR %.0f ms", state.asrMs))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var modelSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Model")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("on-device")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Picker("Model", selection: modelBinding) {
                ForEach(ASRModel.allCases) { model in
                    Text(model.displayName).tag(model)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .disabled(state.isBusy)

            Text(
                "\(state.selectedModel.languages) · \(state.selectedModel.latency) · "
                    + "\(state.selectedModel.downloadSize)"
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(2)

            HStack(spacing: 6) {
                Circle()
                    .fill(state.selectedModelInfo.installed ? Color.green : Color.orange)
                    .frame(width: 6, height: 6)
                Text(modelAvailabilityText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Button("Manage Models…") {
                    state.openSettings(.models)
                }
                .buttonStyle(.link)
                .font(.caption2)
            }
        }
    }

    private var modelAvailabilityText: String {
        if let error = state.modelErrors[state.selectedModel] {
            return error
        }
        if state.selectedModel.isBuiltIn {
            return "Built-in · system-managed"
        }
        if state.downloadingModels.contains(state.selectedModel) {
            let percent = Int(((state.downloadProgress[state.selectedModel] ?? 0) * 100).rounded())
            return "Downloading · \(percent)%"
        }
        if state.selectedModelInfo.installed {
            return "Installed · \(state.selectedModelInfo.formattedSize)"
        }
        if !settings.modelOptions.allowsDownloads {
            return "Not downloaded — downloads are off"
        }
        return "Not downloaded — downloads on Start"
    }

    private var quickStyleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Text Size")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    settings.style.fontSize = max(20, settings.style.fontSize - 2)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(settings.style.fontSize <= 20)

                Text("\(Int(settings.style.fontSize)) pt")
                    .font(.caption.monospacedDigit())
                    .frame(width: 46)

                Button {
                    settings.style.fontSize = min(64, settings.style.fontSize + 2)
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(settings.style.fontSize >= 64)
            }

            HStack(spacing: 8) {
                Text("Lines")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("Lines", selection: linesBinding) {
                    Text("2").tag(2)
                    Text("3").tag(3)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 110)
            }

            Button {
                state.openSettings(.appearance)
            } label: {
                Label("Customize Benshi…", systemImage: "slider.horizontal.3")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)
            .contentShape(Rectangle())
            .padding(.top, 2)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(
                state.isPreparing
                    ? "Preparing…"
                    : (state.isRunning ? "Stop Captions" : "Start Captions")
            ) {
                state.toggle()
            }
            .keyboardShortcut(.space, modifiers: [.command])
            .disabled(state.isPreparing)

            if !state.isOverlayVisible {
                Button("Show Captions Bar") {
                    state.showOverlay()
                }
            }

            Button("Copy Last Line") {
                state.copyLastLine()
            }
            .disabled(state.captionLines.isEmpty)

            Button("Open Screen Recording Settings") {
                state.openScreenRecordingSettings()
            }
        }
    }

    private var quit: some View {
        Button("Quit Benshi") {
            NSApplication.shared.terminate(nil)
        }
    }
}

struct LevelMeter: View {
    let level: Float

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.quaternary)
                Capsule()
                    .fill(.green)
                    .frame(
                        width: max(
                            2,
                            geometry.size.width * CGFloat(min(1, level * 8))
                        )
                    )
            }
        }
        .frame(height: 4)
    }
}
