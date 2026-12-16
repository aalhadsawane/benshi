# Benshi

Live subtitles for anything your Mac plays. Fully on-device.

Named after the *benshi* — the live narrators of Japanese silent cinema.

## What it does

- Captures **system audio** with ScreenCaptureKit and shows live captions in a floating,
  click-through overlay (full-screen safe).
- Runs the speech models **on this Mac** through Core ML and the Neural Engine.
- Ships four selectable engines, including multilingual streaming and the new
  Cohere Transcribe 2.0 Nano.
- Has a **Settings window** with a live preview: typography, text color, glass tint,
  corner radius, panel width, 2–3 lines, position, edge margin and header toggle.
- Has a **model manager** with download progress, installed sizes, deletion and
  per-model options (language, chunk tier, transcript mode).

## Models

| Model | Languages | Latency | Size | Notes |
|---|---|---|---|---|
| **Parakeet EOU 120M** | English | 160 ms | ~210 MB | Default. Smallest and fastest streaming model. |
| **Nemotron Streaming 0.6B** | English | 560 ms | ~600 MB | Larger English streaming model, higher accuracy. |
| **Nemotron Streaming Multilingual 0.6B** | EN · ES · FR · IT · PT · DE · ZH · JA | 0.56–2.24 s | ~600 MB per variant | Streaming. Pick language + chunk tier. Latin-script languages share one pruned model; ZH/JA use the full-vocab variant. |
| **Cohere Transcribe 2.0 Nano** | 14 languages, auto-detected | ~1 s rolling | ~515 MB | Accuracy mode. Re-transcribes a rolling 28 s window and commits on pauses. Verbatim or clean transcripts. |

All models download on first use from Hugging Face and run locally. The Model
Settings screen shows installed sizes and lets you download or delete each one.

## Build

```bash
./scripts/run.sh
# or:
./scripts/bundle.sh release
open dist/Benshi.app
```

Use the **release** build for real use — the debug build is dramatically slower
at loading the larger models. The app is signed ad-hoc with a stable designated
requirement, so the Screen Recording grant survives rebuilds.

First run asks for **Screen & System Audio Recording** permission.

> The first load of Cohere Nano or Nemotron Multilingual may spend up to a minute
> compiling Core ML models. Subsequent launches load from the cache.

## Using Benshi

- Click the menu bar captions icon → **Start Captions**.
- **Customize Benshi…** opens Settings:
  - **Appearance** — font design/weight/size, text color presets + picker, glass
    tint, corner radius, header.
  - **Layout** — 2 or 3 lines, panel width, bottom/center/top position, edge margin.
  - **Models** — download/delete/select models, pick the multilingual language
    and chunk tier, and choose Cohere's transcript mode.
  - **About** — how it works and shortcuts to the log and model cache.
- Changes apply live to a running overlay. Use the Settings preview to see the
  exact caption bar before going live.

## Test engines from the CLI

```bash
# Caption line-break formatter
swift run -c release benshi-cli format

# Installed model cache
swift run -c release benshi-cli models

# Streaming engines
swift run -c release benshi-cli transcribe /path/to/audio.wav
swift run -c release benshi-cli nemotron /path/to/audio.wav
swift run -c release benshi-cli nemotron-multi fr-FR /path/to/audio.wav 1120
swift run -c release benshi-cli cohere /path/to/audio.wav        # real-time paced rolling engine
swift run -c release benshi-cli cohere-batch /path/to/audio.wav  # one-shot window
```

Logs are written to `~/Library/Logs/Benshi.log`.

## Notes

- ScreenCaptureKit requires Screen Recording permission even for audio-only capture.
- Some DRM-protected players block system audio capture.
- Model cache lives in `~/Library/Application Support/FluidAudio/Models`.
- Parakeet EOU and Nemotron Streaming 0.6B are English-only. Cohere Nano's 14
  languages are detected automatically; Nemotron Multilingual uses the language
  selected in Model Settings.
