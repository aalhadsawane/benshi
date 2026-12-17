# Benshi — plan

Live subtitles for anything your Mac plays, fully local.

## Done (v0.4)

- Move control: labeled **Move** pill with a four-way move icon on the right side of the caption bar (replaces the faint left drag icon); still drags and remembers its position.
- README rewritten as a non-technical product page (why Benshi, models, privacy, install, FAQ, screenshots); added `CONTRIBUTING.md` covering dev setup, testing, adding models, privacy rules, PRs and releases.
- Free distribution: GitHub Release `v0.4.0` with `dist/Benshi.zip` + Homebrew tap `aalhadsawane/homebrew-benshi` (`brew tap aalhadsawane/benshi`, `brew trust aalhadsawane/benshi`, `brew install --cask benshi`), no notarization; first-launch approval documented. `scripts/package.sh` builds zip + prints SHA-256.

## Done (v0.3)

- Interactive floating caption bar: idle control strip with Start/Stop, Settings, Close and drag handle; remembers dragged position; settings toggle to snap back.
- In-app Start/Stop also in the Settings sidebar (not only the menu bar).
- Apple SpeechAnalyzer as a built-in zero-download engine (10 languages / 30 locales, system-managed assets, volatile + final streaming).
- Privacy hardening: metadata-only logs (0600, 512 KB cap, transcript opt-in only via `BENSHI_DEBUG_TRANSCRIPTS=1`), FluidAudio log level pinned to warning, microphone capture disabled, hardened runtime, `Allow model downloads` offline switch, documentation in README/SECURITY.md.

## Done (v0.2)

- Menu-bar app, one toggle.
- ScreenCaptureKit system audio, 16 kHz mono.
- Floating frosted-glass overlay, click-through, full-screen safe.
- Apple Live Captions-style line layout: fixed width, 2–3 left-aligned lines,
  newest line pinned to the bottom, width-measured line breaks, stable trailing
  word while the engine is still decoding it.
- **Customization** (Settings window with live preview):
  - font design (System/Rounded/Serif/Mono), weight, size 20–64 pt
  - text color presets + custom color picker
  - glass tint opacity 0–75%, corner radius, header toggle
  - 2 or 3 lines, panel width 600–1400 px
  - position bottom/center/top, edge margin
  - menu quick controls for text size and line count
- **Models** with model manager (download progress, disk usage, delete, select):
  - Parakeet EOU 120M — English, 160 ms streaming, default.
  - Nemotron Streaming 0.6B — English, 560 ms streaming.
  - Nemotron Streaming Multilingual 0.6B — 8 languages, streaming, 560/1120/2240 ms tier.
  - Cohere Transcribe 2.0 Nano — 14 languages auto-detect, rolling accuracy mode
    (28 s window, re-transcribed every ~0.45 s, commits on pauses), verbatim/clean.
- Model-specific options: multilingual language + chunk tier, Cohere transcript mode.
- CLI test commands for every engine and cache inspection.

## Next (v0.3 ideas)

- Per-app audio capture (exclude notifications, pick the app in the menu).
- Built-in Apple SpeechAnalyzer option (zero download, 26+ languages).
- Translation layer (Apple Translation / local LLM) + dual-line captions.
- Subtitle styling presets (Notch bar, movie strip, floating) and per-app settings.
- Global hotkey to toggle captions.
- Transcript history, SRT/VTT export, 30 s rewind.

## Latency budget

| Engine | Chunk/window | Observed |
|---|---|---|
| Parakeet EOU 120M | 160 ms | ~25–35 ms inference per chunk |
| Nemotron Streaming 0.6B | 560 ms | ~15 ms inference per chunk |
| Nemotron Multilingual 0.6B | 1.12 s (default) | ~23 ms inference per chunk, ~32× realtime |
| Cohere Transcribe 2.0 Nano | ~0.45 s rolling over ≤28 s | ~0.6 s per 6–11 s clip warm (release) |

## Technical notes

- ScreenCaptureKit's audio-only stream still requires Screen Recording TCC.
- DRM-protected content may block system-audio capture; plan a virtual-device fallback.
- Cohere Nano's cached model directory: `Models/cohere-transcribe-2.0-nano/q8`
  (encoder + v3 decoder + vocab only; ~530 MB).
- FluidAudio 0.18.6 loads Cohere's `cohere_encoder.mlmodelc` and
  `cohere_decoder_cache_external_v3.mlmodelc`; do not delete those names.
- Use the release build for the app: debug loading of Cohere Nano takes ~23 s, release ~0.6 s.
- TCC grant is preserved across rebuilds by the stable ad-hoc designated
  requirement in `scripts/bundle.sh`.
