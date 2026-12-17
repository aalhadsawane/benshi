import AppKit
import BenshiCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var settings: CaptionSettingsStore

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 920, height: 680)
        .onAppear {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(systemName: "captions.bubble.fill")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.20, green: 0.47, blue: 0.95),
                                        Color(red: 0.36, green: 0.25, blue: 0.86),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text("Benshi")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Live captions · pick model")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 22)
            .padding(.bottom, 18)

            ForEach(SettingsSection.allCases) { section in
                let selected = settings.settingsSection == section
                Button {
                    settings.settingsSection = section
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: section.systemImage)
                            .font(.system(size: 12.5, weight: .medium))
                            .frame(width: 18)
                        Text(section.title)
                            .font(.system(size: 13, weight: selected ? .semibold : .regular))
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(selected ? Color.accentColor.opacity(0.16) : Color.clear)
                    )
                    .foregroundStyle(selected ? Color.accentColor : Color.primary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .padding(.horizontal, 8)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                Divider()
                HStack(spacing: 7) {
                    Circle()
                        .fill(
                            state.isRunning
                                ? Color.green
                                : (state.isPreparing ? Color.orange : Color.secondary.opacity(0.45))
                        )
                        .frame(width: 7, height: 7)
                    Text(
                        state.isRunning
                            ? "Captions live"
                            : (state.isPreparing ? "Preparing…" : "Captions off")
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    Spacer()
                }

                Button {
                    state.toggle()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: state.isRunning ? "stop.fill" : "play.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text(
                            state.isPreparing
                                ? "Preparing…"
                                : (state.isRunning ? "Stop Captions" : "Start Captions")
                        )
                        .font(.system(size: 12, weight: .semibold))
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(
                                state.isRunning
                                    ? Color.red.opacity(0.72)
                                    : Color.accentColor.opacity(0.90)
                            )
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(state.isPreparing)
                .opacity(state.isPreparing ? 0.6 : 1)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 14)
        }
        .frame(width: 192)
        .background(Color(nsColor: .underPageBackgroundColor).opacity(0.55))
    }

    @ViewBuilder
    private var detail: some View {
        switch settings.settingsSection {
        case .appearance:
            AppearanceSettingsView()
        case .layout:
            LayoutSettingsView()
        case .models:
            ModelsSettingsView()
        case .about:
            AboutSettingsView()
        }
    }
}

// MARK: - Appearance

struct AppearanceSettingsView: View {
    @EnvironmentObject private var settings: CaptionSettingsStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SettingsHeader(
                    title: "Appearance",
                    subtitle: "Tune the caption bar. The preview updates as you change it."
                )

                CaptionPreviewPanel()

                SettingsGroup(title: "Typography") {
                    SettingRow("Design") {
                        Picker("", selection: $settings.style.fontDesign) {
                            ForEach(CaptionFontDesign.allCases) { design in
                                Text(design.label).tag(design)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .frame(width: 300)
                    }

                    SettingRow("Weight") {
                        Picker("", selection: $settings.style.fontWeight) {
                            ForEach(CaptionFontWeight.allCases) { weight in
                                Text(weight.label).tag(weight)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 150)
                    }

                    SettingRow("Font size") {
                        HStack(spacing: 12) {
                            Slider(value: $settings.style.fontSize, in: 20...64, step: 1)
                            Text("\(Int(settings.style.fontSize)) pt")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 48, alignment: .trailing)
                        }
                    }
                }

                SettingsGroup(title: "Color & glass") {
                    SettingRow("Text color") {
                        textColorControls
                    }

                    SettingRow("Glass tint", subtitle: "Lower is more see-through") {
                        HStack(spacing: 12) {
                            Slider(value: $settings.style.tintOpacity, in: 0...0.75, step: 0.01)
                            Text("\(Int((settings.style.tintOpacity * 100).rounded()))%")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 48, alignment: .trailing)
                        }
                    }

                    SettingRow("Corner radius") {
                        HStack(spacing: 12) {
                            Slider(value: $settings.style.cornerRadius, in: 6...40, step: 1)
                            Text("\(Int(settings.style.cornerRadius)) px")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 48, alignment: .trailing)
                        }
                    }

                    SettingRow("Header", subtitle: "Show status, waveform and model name in the control bar") {
                        Toggle("Show caption header", isOn: $settings.style.showHeader)
                            .labelsHidden()
                    }
                }

                HStack {
                    Spacer()
                    Button("Reset appearance to defaults") {
                        settings.resetAppearance()
                    }
                }
            }
            .padding(26)
        }
    }

    private var textColorControls: some View {
        HStack(spacing: 10) {
            ForEach(CaptionColor.presets, id: \.name) { preset in
                Button {
                    settings.style.textColor = preset.color
                } label: {
                    Circle()
                        .fill(preset.color.color)
                        .frame(width: 21, height: 21)
                        .overlay(
                            Circle().stroke(.black.opacity(0.16), lineWidth: 1)
                        )
                        .overlay(
                            Circle()
                                .stroke(
                                    Color.accentColor,
                                    lineWidth: settings.style.textColor == preset.color ? 2.5 : 0
                                )
                                .padding(-3.5)
                        )
                }
                .buttonStyle(.plain)
                .help(preset.name)
            }

            ColorPicker(
                "",
                selection: Binding(
                    get: { settings.style.textColor.color },
                    set: { settings.style.textColor = CaptionColor(color: $0) }
                ),
                supportsOpacity: false
            )
            .labelsHidden()
            .help("Custom color")
        }
    }
}

// MARK: - Layout

struct LayoutSettingsView: View {
    @EnvironmentObject private var settings: CaptionSettingsStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SettingsHeader(
                    title: "Layout",
                    subtitle: "Where the caption bar sits and how much room it has."
                )

                CaptionPreviewPanel()

                SettingsGroup(title: "Caption bar") {
                    SettingRow("Lines", subtitle: "Newest line always sits at the bottom") {
                        Picker("", selection: $settings.style.maxLines) {
                            Text("2 lines").tag(2)
                            Text("3 lines").tag(3)
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .frame(width: 180)
                    }

                    SettingRow("Width", subtitle: "Clamped to fit the display") {
                        HStack(spacing: 12) {
                            Slider(value: $settings.style.panelWidth, in: 600...1_400, step: 10)
                            Text("\(Int(settings.style.panelWidth)) px")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 54, alignment: .trailing)
                        }
                    }
                }

                SettingsGroup(title: "Position") {
                    SettingRow("Screen position") {
                        Picker(
                            "",
                            selection: Binding(
                                get: { settings.style.position },
                                set: { settings.setPosition($0) }
                            )
                        ) {
                            ForEach(CaptionPosition.allCases) { position in
                                Text(position.label).tag(position)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .frame(width: 240)
                    }

                    if settings.style.hasCustomCenter {
                        SettingRow(
                            "Moved by hand",
                            subtitle: "The bar remembers where you dragged it."
                        ) {
                            Button("Snap to \(settings.style.position.label)") {
                                settings.clearCustomCenter()
                            }
                            .controlSize(.small)
                        }
                    }

                    SettingRow("Edge margin", subtitle: "Visible gap from the bottom or top edge") {
                        let isFixed = settings.style.position == .center
                            || settings.style.hasCustomCenter
                        HStack(spacing: 12) {
                            Slider(value: $settings.style.screenMargin, in: 0...200, step: 1)
                                .disabled(isFixed)
                            Text(
                                isFixed
                                    ? "—"
                                    : "\(Int(settings.style.screenMargin)) px"
                            )
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 54, alignment: .trailing)
                        }
                        .opacity(isFixed ? 0.45 : 1)
                    }
                }

                HStack {
                    Spacer()
                    Button("Reset layout to defaults") {
                        settings.resetLayout()
                    }
                }
            }
            .padding(26)
        }
    }
}

// MARK: - Models

struct ModelsSettingsView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var settings: CaptionSettingsStore

    private var isBusy: Bool { state.isBusy }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SettingsHeader(
                    title: "Models",
                    subtitle: "Everything runs on this Mac. Download once, then switch freely."
                )

                if state.isBusy {
                    HStack(spacing: 8) {
                        Image(systemName: "pause.circle.fill")
                            .foregroundStyle(.orange)
                        Text("Stop captions to switch, download or delete models.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Color.orange.opacity(0.10))
                    )
                }

                SettingsGroup(title: "Privacy") {
                    SettingRow(
                        "Allow model downloads",
                        subtitle: "Off means no network at all. Installed models still work."
                    ) {
                        Toggle("Allow model downloads", isOn: $settings.modelOptions.allowsDownloads)
                            .labelsHidden()
                            .disabled(isBusy)
                    }
                    Text(
                        "Benshi never uploads audio or transcripts. Network access is only used to download missing models from Hugging Face and Apple's system speech assets."
                    )
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 6)
                }

                ForEach(ASRModel.allCases) { model in
                    ModelCard(model: model)
                }

                Text(
                    "Downloadable models are fetched from Hugging Face the first time and stored in "
                        + "~/Library/Application Support/FluidAudio/Models. Apple SpeechAnalyzer is built into macOS and managed by the system."
                )
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.top, 2)
            }
            .padding(26)
        }
    }
}

struct ModelCard: View {
    let model: ASRModel
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var settings: CaptionSettingsStore

    private var isSelected: Bool { state.selectedModel == model }
    private var isInstalled: Bool { state.installedInfo[model]?.installed ?? false }
    private var isDownloading: Bool { state.downloadingModels.contains(model) }
    private var isBusy: Bool { state.isBusy }
    private var downloadsAllowed: Bool { settings.modelOptions.allowsDownloads }

    private var multilingualVariantInstalled: Bool {
        let directory = ModelStorage.nemotronMultilingualVariantDirectory(
            language: settings.modelOptions.languageCode,
            chunkMs: settings.modelOptions.nemotronChunkMs
        )
        return FileManager.default.fileExists(
            atPath: directory.appendingPathComponent("metadata.json").path
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 7) {
                        Text(model.displayName)
                            .font(.system(size: 15, weight: .semibold))
                        Text(model.badge)
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(0.7)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.primary.opacity(0.07)))
                        if isSelected {
                            Text("SELECTED")
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(0.7)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.accentColor))
                        }
                    }

                    Text(model.detail)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("\(model.languages) · \(model.latency) · \(model.downloadSize)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Spacer(minLength: 8)

                if isSelected {
                    Label("In use", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .padding(.top, 1)
                } else {
                    Button("Use") {
                        state.selectModel(model)
                    }
                    .disabled(isBusy || isDownloading)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            if model.supportsLanguageSelection {
                if model == .appleSpeech {
                    appleSpeechOptions
                } else {
                    multilingualOptions
                }
            }
            if model == .cohereNano {
                cohereOptions
            }

            Divider()

            HStack(spacing: 10) {
                modelStatus
                Spacer(minLength: 10)
                modelActions
            }

            if let error = state.modelErrors[model] {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    isSelected ? Color.accentColor.opacity(0.55) : Color.primary.opacity(0.07),
                    lineWidth: isSelected ? 1.5 : 1
                )
        )
    }

    @ViewBuilder
    private var modelStatus: some View {
        if model.isBuiltIn {
            HStack(spacing: 7) {
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 7, height: 7)
                Text("Built-in · zero download · system-managed")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        } else if isDownloading {
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: state.downloadProgress[model] ?? 0)
                    .frame(width: 190)
                Text(state.downloadStatus[model] ?? "Downloading…")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        } else if isInstalled {
            HStack(spacing: 7) {
                Circle().fill(Color.green).frame(width: 7, height: 7)
                Text("Installed · \(state.installedInfo[model]?.formattedSize ?? "")")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                if model == .nemotronMultilingual, !multilingualVariantInstalled {
                    Text(
                        downloadsAllowed
                            ? "· selected variant not downloaded"
                            : "· selected variant missing · downloads off"
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                }
            }
        } else {
            HStack(spacing: 7) {
                Circle().fill(Color.orange).frame(width: 7, height: 7)
                Text(
                    !downloadsAllowed
                        ? "Not downloaded — downloads are off"
                        : (isSelected
                            ? "Not downloaded — downloads when you press Start"
                            : "Not downloaded")
                )
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var modelActions: some View {
        if model.isBuiltIn {
            EmptyView()
        } else if isDownloading {
            EmptyView()
        } else if isInstalled {
            if model == .nemotronMultilingual, !multilingualVariantInstalled {
                Button("Download Variant") {
                    state.downloadModel(model)
                }
                .disabled(isBusy || !downloadsAllowed)
                .help(
                    downloadsAllowed
                        ? "Download the selected language and chunk tier"
                        : "Turn on Allow model downloads in Privacy"
                )
                .controlSize(.small)
            }
            Button("Delete", role: .destructive) {
                state.deleteModel(model)
            }
            .disabled(isBusy)
            .controlSize(.small)
        } else {
            Button("Download") {
                state.downloadModel(model)
            }
            .disabled(isBusy || !downloadsAllowed)
            .help(
                downloadsAllowed
                    ? "Download this model"
                    : "Turn on Allow model downloads in Privacy"
            )
            .controlSize(.small)
        }
    }

    private var appleSpeechOptions: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text("Locale")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 74, alignment: .leading)
                Picker("", selection: $settings.modelOptions.languageCode) {
                    ForEach(model.languageOptions) { language in
                        Text(language.name).tag(language.code)
                    }
                }
                .labelsHidden()
                .frame(width: 220)
                Spacer()
            }
            Text(
                downloadsAllowed
                    ? "English is ready out of the box. Other locales use Apple's system-managed assets and may download on first Start. No model download is managed by Benshi."
                    : "Downloads are off. Only locales whose Apple Speech assets are already installed on this Mac will start."
            )
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.035))
        )
        .disabled(isBusy)
        .opacity(isBusy ? 0.55 : 1)
    }

    private var multilingualOptions: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text("Language")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 74, alignment: .leading)
                Picker("", selection: $settings.modelOptions.languageCode) {
                    ForEach(model.languageOptions) { language in
                        Text(language.name).tag(language.code)
                    }
                }
                .labelsHidden()
                .frame(width: 170)
                Spacer()
            }

            HStack(spacing: 10) {
                Text("Chunk tier")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 74, alignment: .leading)
                Picker("", selection: $settings.modelOptions.nemotronChunkMs) {
                    ForEach(NemotronChunkTier.all) { tier in
                        Text("\(tier.label) · \(tier.ms) ms").tag(tier.ms)
                    }
                }
                .labelsHidden()
                .frame(width: 190)
                Spacer()
            }

            Text(multilingualTierHint)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.035))
        )
        .disabled(isBusy)
        .opacity(isBusy ? 0.55 : 1)
    }

    private var multilingualTierHint: String {
        let tier =
            NemotronChunkTier.all.first(where: { $0.ms == settings.modelOptions.nemotronChunkMs })
            ?? NemotronChunkTier.all[1]
        let isCJK = settings.modelOptions.languageCode.hasPrefix("zh")
            || settings.modelOptions.languageCode.hasPrefix("ja")
        return isCJK
            ? "\(tier.detail). Chinese/Japanese use the full-vocab variant and prefer Balanced or Accurate."
            : "\(tier.detail). Latin-script languages share one pruned model."
    }

    private var cohereOptions: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text("Transcript")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 74, alignment: .leading)
                Picker("", selection: $settings.modelOptions.cohereTranscriptMode) {
                    ForEach(CohereTranscriptMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 170)
                Text(settings.modelOptions.cohereTranscriptMode.detail)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
            }
            Text("Language is detected automatically. Rolling accuracy mode re-transcribes a 28 s window and commits on pauses. First load compiles Core ML and can take up to a minute.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.035))
        )
        .disabled(isBusy)
        .opacity(isBusy ? 0.55 : 1)
    }
}

// MARK: - About

struct AboutSettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) {
                        Image(systemName: "captions.bubble.fill")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 0.20, green: 0.47, blue: 0.95),
                                                Color(red: 0.36, green: 0.25, blue: 0.86),
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Benshi · Live Captions")
                                .font(.system(size: 24, weight: .bold))
                            Text("Live captions for anything your Mac plays. Pick your model.")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                SettingsGroup(title: "How it works") {
                    VStack(alignment: .leading, spacing: 10) {
                        AboutLine(
                            icon: "cpu",
                            title: "Model choice, unlike Apple Live Captions",
                            detail: "Five engines: Parakeet EOU, Nemotron Streaming, Nemotron Multilingual, Cohere Transcribe 2.0 Nano and built-in Apple SpeechAnalyzer."
                        )
                        AboutLine(
                            icon: "speaker.wave.2.fill",
                            title: "System audio capture",
                            detail: "ScreenCaptureKit taps what your Mac is playing, app by app, without notifications."
                        )
                        AboutLine(
                            icon: "eye.slash.fill",
                            title: "Nothing leaves the machine",
                            detail: "No telemetry. Audio and transcripts stay on-device and are never logged. Model downloads are the only network access, and can be turned off."
                        )
                        AboutLine(
                            icon: "captions.bubble.fill",
                            title: "A control bar you can move",
                            detail: "Start, stop, drag and close from the floating bar itself. Two or three width-measured lines stay left aligned with the newest line pinned to the bottom."
                        )
                    }
                    .padding(.vertical, 8)
                }

                SettingsGroup(title: "Files") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Debug log")
                                    .font(.system(size: 13))
                                Text("~/Library/Logs/Benshi.log")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Reveal") {
                                NSWorkspace.shared.activateFileViewerSelecting([
                                    URL(fileURLWithPath: NSHomeDirectory())
                                        .appendingPathComponent("Library/Logs/Benshi.log")
                                ])
                            }
                            .controlSize(.small)
                        }
                        Divider()
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Model cache")
                                    .font(.system(size: 13))
                                Text("~/Library/Application Support/FluidAudio/Models")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Reveal") {
                                NSWorkspace.shared.activateFileViewerSelecting([
                                    ModelStorage.modelsDirectory()
                                ])
                            }
                            .controlSize(.small)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Text("Version 0.4.0")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(26)
        }
    }
}

struct AboutLine: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Shared settings chrome

struct SettingsHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 22, weight: .bold))
            Text(subtitle)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
        }
    }
}

struct SettingsGroup<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            VStack(spacing: 0) {
                content
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.72))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 1)
            )
        }
    }
}

struct SettingRow<Content: View>: View {
    let title: String
    let subtitle: String?
    let content: Content

    init(_ title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13))
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(width: 170, alignment: .leading)

            content
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.vertical, 8)
    }
}

/// Live bar preview on a video-like gradient, using in-window blur so the
/// glass tint and transparency are visible in the settings window.
struct CaptionPreviewPanel: View {
    @EnvironmentObject private var settings: CaptionSettingsStore
    @EnvironmentObject private var state: AppState

    private let sample =
        "The quick brown fox jumps over the lazy dog. Benshi turns anything your Mac plays into live subtitles, fully on-device, with no cloud in sight. Every word stays on this Mac: your meetings, your videos, your calls. Nothing is uploaded, nothing is logged, and it all keeps up in real time."

    var body: some View {
        let style = settings.style
        let metrics = CaptionMetrics(style: style, screenWidth: 4_000)
        let scale = min(1, 650 / metrics.panelWidth)
        let formatted = CaptionFormatter(maxWidth: metrics.lineTextWidth, style: style)
            .lines(for: sample, includeTrailingPartial: true)
        let lines = state.captionLines.isEmpty ? formatted : state.captionLines
        let bar = CaptionBarView(
            phase: .live,
            lines: lines,
            level: 0.16,
            modelName: state.selectedModel.shortName,
            style: style,
            metrics: metrics,
            inWindowBlur: true,
            isInteractive: false
        )
        .scaleEffect(scale)
        .frame(
            width: metrics.panelWidth * scale,
            height: metrics.panelHeight * scale
        )
        .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 6)

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.20, blue: 0.35),
                    Color(red: 0.22, green: 0.14, blue: 0.34),
                    Color(red: 0.08, green: 0.08, blue: 0.10),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            switch style.position {
            case .bottom:
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    bar.padding(.bottom, 2)
                }
            case .top:
                VStack(spacing: 0) {
                    bar.padding(.top, 2)
                    Spacer(minLength: 0)
                }
            case .center:
                bar
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: max(132, metrics.panelHeight * scale + 28))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.07), lineWidth: 1)
        )
        .overlay(
            Text("LIVE PREVIEW")
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.42))
                .padding(12),
            alignment: .topLeading
        )
    }
}
