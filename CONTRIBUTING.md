# Contributing to Benshi

Thanks for wanting to make Benshi better! Bug fixes, new speech models, UI polish, docs, and test audio are all welcome.

Benshi is a native SwiftUI menu-bar app built with Swift Package Manager. You do not need an Xcode project — the Command Line Tools and Swift toolchain are enough to build and run it.

## Ways to contribute

- **Report a bug** with your macOS version, Mac chip, Benshi version, selected model, and steps to reproduce. Synthetic or non-sensitive audio is best; the metadata log at `~/Library/Logs/Benshi.log` never contains caption text.
- **Suggest a model** by opening an issue with its name, license, language coverage, and whether a Core ML / streaming build exists.
- **Improve the UI, settings, docs, or model manager.**
- **Add a test or a CLI check** for an engine or formatter edge case.
- **Report security or privacy issues privately** — see [SECURITY.md](SECURITY.md), please do not open a public issue for an unfixed vulnerability.

## Development setup

Requirements:

- Apple silicon Mac running macOS 26 (Tahoe) or later
- Xcode Command Line Tools (`xcode-select --install`), which include Swift and the macOS 26 SDK
- Optional: full Xcode for Instruments and profiling

Clone and run:

```bash
git clone https://github.com/aalhadsawane/benshi.git
cd benshi
./scripts/run.sh
```

`run.sh` runs `./scripts/bundle.sh release` and opens `dist/Benshi.app`. Use the release build for real use: the debug build is dramatically slower at loading the larger models.

```bash
# Debug bundle (useful for breakpoints/logging)
./scripts/bundle.sh debug
open dist/Benshi.app

# Make the distributable zip and print its SHA-256
./scripts/package.sh
```

First launch asks for **Screen & System Audio Recording** permission. Local bundles are ad-hoc signed with the hardened runtime and a stable designated requirement (`com.aalhadsawane.benshi`), so the permission survives rebuilds. If you need to reset it:

```bash
tccutil reset ScreenCapture com.aalhadsawane.benshi
```

There is no `.xcodeproj`; open `Package.swift` in Xcode if you prefer, or build from the terminal.

## Project layout

| Path | What lives there |
|---|---|
| `Sources/BenshiCore/` | Streaming ASR engines (`ParakeetEngine`, `NemotronEngine`, `NemotronMultilingualEngine`, `CohereNanoEngine`, `AppleSpeechEngine`), model metadata/download/storage, caption formatter/metrics/style, metadata-only logging and privacy helpers. |
| `Sources/Benshi/` | The menu-bar app: `AppState`, ScreenCaptureKit capture, the floating `OverlayController` / `CaptionBarView`, Settings, and `CaptionSettingsStore`. |
| `Sources/BenshiCLI/` | `benshi-cli` harness for testing engines, models, and formatting without the UI. |
| `Resources/Info.plist` | App bundle metadata, version, and privacy usage strings. |
| `scripts/` | `bundle.sh` (build + sign app), `run.sh`, `package.sh` (zip for releases), `release.sh` (optional paid Developer ID notarization). |
| `docs/screenshots/` | Real app screenshots used in the README. |

## Test engines from the CLI

Run with `-c release`:

```bash
swift run -c release benshi-cli format
swift run -c release benshi-cli models
swift run -c release benshi-cli transcribe /path/to/audio.wav
swift run -c release benshi-cli nemotron /path/to/audio.wav
swift run -c release benshi-cli nemotron-multi fr-FR /path/to/audio.wav 1120
swift run -c release benshi-cli cohere /path/to/audio.wav        # real-time paced rolling engine
swift run -c release benshi-cli cohere-batch /path/to/audio.wav  # one-shot window
swift run -c release benshi-cli apple /path/to/audio.wav en-US   # built-in Apple SpeechAnalyzer
```

Generate synthetic speech for manual tests with `say`, for example:

```bash
say -v Samantha --file-format=WAVE --data-format=LEI16@16000 -o /tmp/test.wav \
  "This is a test of live captions."
swift run -c release benshi-cli cohere /tmp/test.wav
```

You can open Settings directly to a section during development:

```bash
open dist/Benshi.app --args --settings --section models
# sections: appearance, layout, models, about
```

## Manual test checklist for UI changes

1. Launch the app: the idle **LIVE CAPTIONS · Off** bar appears with Start, Move, Settings, and Close.
2. Press **Start** and play audio (a YouTube video or `say` output via `afplay`). Captions update live in 2–3 left-aligned lines with the newest line pinned to the bottom.
3. Drag the **Move** pill: the bar follows and remembers its position. Restart the app to confirm it opens where you left it.
4. Press **Stop**; captions clear and the bar returns to its idle height.
5. Press **Settings** from the bar or menu: check the live preview, change font/tint/lines/width, and confirm changes apply while captions run.
6. Press **Close** on the bar: it closes and stops captions. Reopen from the menu bar → **Show Captions Bar**.
7. In **Models**, toggle **Allow model downloads** off: an uninstalled model should refuse to start with a clear message, while an installed model keeps working with no network activity.
8. Confirm `~/Library/Logs/Benshi.log` stays metadata-only (`0600`, capped at 512 KB).

For longer terminal debugging only, launching with `BENSHI_DEBUG_TRANSCRIPTS=1` adds caption lines to the local log. Never enable that for normal use.

## Adding a new speech model

1. Add a case to `ASRModel` in `Sources/BenshiCore/ASRModel.swift` with all display metadata, language options, and feature flags (`supportsLanguageSelection`, `supportsChunkTiers`, etc.).
2. Implement an engine conforming to `StreamingEngine` (`prepare`, `setHandlers`, `feed`, `finish`, `reset`), or wrap a FluidAudio manager as the existing engines do. Return partials while decoding and a final transcript on end-of-utterance.
3. Register it in `ASREngineFactory.makeEngine`.
4. Teach `ModelStorage` and `ModelDownloader` where it lives, how to check installation, and how to download/delete it. Keep the download path confined to the model cache.
5. Update the offline guard in `AppState.offlineBlockReason()` (and/or the engine, as `AppleSpeechEngine` does) so missing weights are never fetched when **Allow model downloads** is off.
6. Add a CLI command or subcommand in `Sources/BenshiCLI/BenshiCLI.swift`, test it on synthetic audio, and update the model table in `README.md`.
7. The model manager and model picker iterate `ASRModel.allCases`, so they pick up the new model automatically.

## Privacy and security rules (please keep these)

- **Never log caption text by default.** Use `BenshiLog` for metadata only; transcripts stay in memory. The opt-in `BENSHI_DEBUG_TRANSCRIPTS=1` path is for local debugging only.
- **Audio is memory-only.** Do not write captured audio to disk, temp files, or logs.
- **Capture system audio only.** Keep `captureMicrophone = false` and `excludesCurrentProcessAudio = true`.
- **No telemetry, analytics, crash or ad SDKs.** Network access is only for model downloads; respect `ModelOptions.allowsDownloads` everywhere.
- Keep the app locked to `https://huggingface.co` (see `BenshiPrivacy.configureAppLogging()`) and do not forward shell tokens.
- Avoid new dependencies unless discussed in an issue first; FluidAudio is pinned exactly for a reason.
- Update [SECURITY.md](SECURITY.md) if a change affects privacy, permissions, networking, or packaging.

## Pull requests

1. Fork the repo and branch from `main` (`feat/...`, `fix/...`, `docs/...`).
2. Keep commits focused and write clear messages (what changed and why).
3. Build in release, run the relevant CLI checks, and run the manual checklist for any UI change.
4. Attach a before/after screenshot or short screen recording for visual changes.
5. Open a pull request describing the problem, the approach, how you tested it, and anything left out. Link related issues.

Contributions are licensed under the project's [MIT License](LICENSE). Be kind and constructive; everyone here is learning.

## Releases (maintainers)

Benshi is distributed free via GitHub Releases and a Homebrew tap (no paid Apple Developer notarization).

1. Bump the version in `Resources/Info.plist` (`CFBundleShortVersionString`) and the `Version x.y.z` text in `SettingsView.swift` → About.
2. Run `./scripts/package.sh` to build `dist/Benshi.app`, create `dist/Benshi.zip`, and print its SHA-256.
3. Commit, push, and create the release: `gh release create vX.Y.Z dist/Benshi.zip --title "Benshi vX.Y.Z" --notes "…"`.
4. Update `Casks/benshi.rb` in the [aalhadsawane/homebrew-benshi](https://github.com/aalhadsawane/homebrew-benshi) tap: set `version "X.Y.Z"` and `sha256 "<output from package.sh>"`, then push the tap.
5. Check the install path:
   ```bash
   brew tap aalhadsawane/benshi
   brew trust aalhadsawane/benshi   # once on Homebrew 7+
   brew audit --cask --online aalhadsawane/benshi/benshi
   brew style aalhadsawane/benshi
   brew fetch --cask aalhadsawane/benshi/benshi
   ```
6. Because the build is not notarized, users approve the first launch once in **System Settings → Privacy & Security → Open Anyway**; the cask caveats and README explain this.
7. If the project ever enrolls in the Apple Developer Program, `scripts/release.sh` signs with a Developer ID, notarizes, staples, and packages the zip.
