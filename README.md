# Benshi — Live Captions for macOS

Live captions for anything your Mac plays — YouTube, movies, calls, anything with audio. Fully on-device.

Most live-caption apps lock you into a single speech model. Benshi treats ASR as a choice: use Apple's built-in SpeechAnalyzer with zero download, or download the model that fits your language, Mac, and accuracy/latency budget. Same on-device promise, your model.

Named after the *benshi* — the live narrators of Japanese silent cinema.

![Benshi live captions control bar showing on-device captions over video](docs/screenshots/caption-bar.png)

## Why Benshi over Apple Live Captions

Apple's Live Captions is great if you want the system default. Benshi keeps everything local and adds the parts power users ask for:

| | Apple Live Captions | Benshi |
|---|---|---|
| Speech model | Apple's built-in model only | **Five selectable engines**: Parakeet EOU, Nemotron Streaming, Nemotron Multilingual, Cohere Transcribe 2.0 Nano, and built-in Apple SpeechAnalyzer |
| Language + accuracy tuning | Fixed | Pick the model, language, chunk tier and transcript mode that fit |
| Offline / network control | System-managed | Download once, then flip **Allow model downloads** off for a hard offline switch |
| Caption look | System style | Font, size, weight, colors, glass tint, corner radius, 2–3 lines, width and screen position, with a live preview |
| Controls | System placement | Floating control bar: **Start/Stop, Settings, Close** and drag-to-move directly on the bar. Remembers where you put it |
| Privacy | On-device | On-device, no telemetry, transcript-free logs, no audio or transcript written to disk |

## What it does

- Captures **system audio** with ScreenCaptureKit (no microphone, excludes Benshi's own audio) and shows live captions in a floating overlay that stays above full-screen video.
- Runs speech models **on this Mac** through Core ML and the Neural Engine, or through Apple's system speech process.
- Has a **floating control bar**: Start/Stop toggle, drag handle to move it anywhere, Settings button, and a close button. When idle it's a slim control strip; when live it expands to show captions.
- Apple Live Captions–style line layout: fixed width, 2–3 left-aligned lines, newest line pinned to the bottom, width-measured line breaks, and a stable trailing word while the model is still decoding.
- A **Settings window** with a live preview: typography, text color and presets, glass tint, corner radius, panel width, line count, position, edge margin, and header toggle.
- A **model manager**: download progress, installed sizes, per-model deletion, and per-model options (language, chunk tier, transcript mode).
- **Privacy by default**: no telemetry, metadata-only logs, and an offline switch that stops all downloads. See [SECURITY.md](SECURITY.md).

## Models

| Model | Languages | Latency | Download | Notes |
|---|---|---|---|---|
| **Parakeet EOU 120M** | English | 160 ms | ~210 MB | Default. Smallest and fastest streaming model, built for live captions. |
| **Nemotron Streaming 0.6B** | English | 560 ms | ~600 MB | Larger English streaming model, higher accuracy. |
| **Nemotron Streaming Multilingual 0.6B** | EN · ES · FR · IT · PT · DE · ZH · JA | 0.56–2.24 s | ~600 MB per variant | Streaming. Pick language + chunk tier. Latin-script languages share one pruned model; ZH/JA use the full-vocab variant. |
| **Cohere Transcribe 2.0 Nano** | 14 languages, auto-detected | ~1 s rolling | ~515 MB | Accuracy mode. Re-transcribes a rolling 28 s window and commits on pauses. Verbatim or clean transcripts. |
| **Apple SpeechAnalyzer** | 10 languages · 30 locales | Streaming | **Built-in · 0 MB** | Zero-download Apple system model with volatile + final results. English works out of the box; other locales use Apple's system-managed assets on first Start. |

The first four download from Hugging Face on first use (or when you press Download in Settings → Models). Apple SpeechAnalyzer is built into macOS and managed by the system. You can switch engines whenever captions are stopped, and delete any downloaded model from the model manager.

![Benshi Settings showing the Privacy switch and model manager](docs/screenshots/settings-models.png)

## Build

```bash
./scripts/run.sh
# or:
./scripts/bundle.sh release
open dist/Benshi.app
```

Use the **release** build for real use — the debug build is dramatically slower at loading the larger models. The app is signed ad-hoc with the hardened runtime and a stable designated requirement, so the Screen Recording grant survives rebuilds.

First run asks for **Screen & System Audio Recording** permission.

> The first load of Cohere Nano or Nemotron Multilingual may spend up to a minute compiling Core ML models. Subsequent launches load from the cache.

## Notarize & distribute

Right now Benshi is ad-hoc signed for local use, so other Macs will reject it with a Gatekeeper warning (`spctl` reports `rejected`). Fixing that means joining the Apple Developer Program, signing with a **Developer ID Application** certificate, and notarizing.

**What it costs**

- **Apple Developer Program: 99 USD per membership year** (billed in local currency where available; taxes may apply). This is the only mandatory cost. Fee waivers exist for eligible nonprofits, accredited educational institutions, and government entities.
- **Notarization itself has no per-submission fee** — it is included with the membership. Signing certificates and Apple's `notarytool`/`stapler` tools are free. You do **not** need to buy hardware or extra software; `notarytool`, `stapler`, and `spctl` are already installed on this Mac via the Command Line Tools.
- Optional: a domain name if you want a download page — GitHub Releases is free.
- Individual and organization enrollments are the same price; organizations also need a free D-U-N-S number and a legal entity. Individual enrollment is faster for a personal project.

**Steps**

1. **Enroll** at [developer.apple.com/programs](https://developer.apple.com/programs) ($99/year). Use an Apple ID with two-factor authentication. For direct download (not the Mac App Store), you get a **Developer ID Application** certificate.
2. **Create and install the certificate.** In [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/certificates/list) choose **Developer ID Application**, upload a CSR (Keychain Access → Certificate Assistant → Request a Certificate From a Certificate Authority), download the `.cer`, and double-click to install it in your login keychain. Confirm it is visible:
   ```bash
   security find-identity -v -p codesigning
   ```
3. **Store notary credentials once.** Create an app-specific password at [appleid.apple.com](https://appleid.apple.com) (Sign-In and Security → App-Specific Passwords), find your Team ID in the developer account membership page, then:
   ```bash
   xcrun notarytool store-credentials "benshi-notary" \
     --apple-id "you@example.com" \
     --team-id "YOUR_TEAM_ID" \
     --password "your-app-specific-password"
   ```
4. **Build, sign, notarize, staple, and verify** with the release script:
   ```bash
   DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)" ./scripts/release.sh
   ```
   `scripts/bundle.sh` signs with `--timestamp --options runtime`, `release.sh` zips the app, submits it to `notarytool --wait`, staples the ticket with `xcrun stapler`, and runs `spctl -a -vvv -t install` plus `codesign --verify --deep --strict`. The script also creates the final `dist/Benshi.zip` after stapling so the distributed zip carries the ticket.
5. **Share `dist/Benshi.zip`.** On another Mac, Gatekeeper should accept it without an override. Notarization is a malware scan, not a replacement for the App Sandbox; for a hardened public release, see the sandbox migration checklist in [SECURITY.md](SECURITY.md).

## Using Benshi

- Launch Benshi: a slim **Live Captions** control bar appears at the bottom of the screen (or wherever you last dragged it).
- Click **Start** on the bar (or the menu bar icon) to start captioning. **Stop** ends the session.
- Drag the **≡ handle** on the left of the bar to move it. Benshi remembers the position; **Snap to position** in Settings → Layout returns it to the preset placement.
- Click **✕** on the bar to close the bar and stop captioning. Reopen it from the menu bar icon → **Show Captions Bar**.
- The bar is the status display too: `LIVE CAPTIONS · MODEL NAME`, a small waveform, and live captions when running; `LIVE CAPTIONS · Off` when idle.
- Menu bar icon → **Customize Benshi…** / **Manage Models…** opens Settings:
  - **Appearance** — font design/weight/size, text color presets + picker, glass tint, corner radius, header.
  - **Layout** — 2 or 3 lines, panel width, bottom/center/top position, edge margin, snap back to preset.
  - **Models** — privacy switch, download/delete/select models, language, chunk tier and transcript mode.
  - **About** — how it works and shortcuts to the log and model cache.
- Changes apply live to the running overlay. The Settings preview uses your real style and, while captions are running, your live lines.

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
swift run -c release benshi-cli apple /path/to/audio.wav en-US   # built-in Apple SpeechAnalyzer
```

## Privacy & security

- **No telemetry or analytics SDKs.** Audio and transcripts never leave this Mac.
- **Transcripts are not logged.** `~/Library/Logs/Benshi.log` contains metadata only, is owner-only (`0600`), and is capped at 512 KB. Set `BENSHI_DEBUG_TRANSCRIPTS=1` when launching from a terminal only if you explicitly want transcript lines in the local log.
- **Audio never hits disk.** Captured PCM stays in memory and is discarded when you stop.
- **Download-only network.** Network access is used only for model downloads from `https://huggingface.co` and Apple's system speech assets. The app locks the downloader to public Hugging Face and clears shell `HF_TOKEN`/registry overrides at launch, so tokens and alternate registries from your shell are never used. Turn off **Allow model downloads** in Settings → Models to refuse all downloads; installed models keep working. Missing models then show a clear message instead of fetching.
- **Verified offline live session:** with downloads turned off, an installed model ran live captions with zero open network sockets, wrote no audio or caption text to disk, and kept `Benshi.log` metadata-only at `0600`.
- **Hardened runtime** on the signed app; one pinned third-party dependency (`FluidAudio 0.18.6`), with no transitive package dependencies.
- **Least-privilege capture**: microphone capture is explicitly disabled and Benshi's own audio is excluded.

Full threat model, guarantees, audit notes and pre-distribution checklist: [SECURITY.md](SECURITY.md).

## Notes

- ScreenCaptureKit requires Screen Recording permission even for audio-only capture.
- Some DRM-protected players block system audio capture.
- Downloaded model cache lives in `~/Library/Application Support/FluidAudio/Models`.
- Logs live in `~/Library/Logs/Benshi.log`.
- Parakeet EOU and Nemotron Streaming 0.6B are English-only. Cohere Nano's 14 languages are detected automatically; Nemotron Multilingual uses the language selected in Model Settings.
- The local development build is ad-hoc signed for this Mac (not notarized, not App Sandboxed). See SECURITY.md for the release checklist.
