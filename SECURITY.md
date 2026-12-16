# Security & Privacy — Benshi

Benshi is a local, on-device live captions app for macOS. This document describes what it guarantees, what it touches, and what remains before distributing a public build.

## Privacy guarantees

| Area | What Benshi does |
|---|---|
| Audio | System audio is captured in memory (16 kHz mono PCM) and streamed to the on-device engine. Audio is **never written to disk** and is discarded on Stop. |
| Network | **No uploads, no telemetry, no analytics, no crash-reporting SDKs.** Network access is used only to download missing models from `huggingface.co` and, for Apple SpeechAnalyzer, Apple's system-managed speech assets. |
| Transcripts | Kept in memory for the caption bar and for the Settings live preview. Not saved to a transcript history or disk. |
| Logs | `~/Library/Logs/Benshi.log` is metadata-only (start/stop, model selected, prepare status, permission/capture errors). It is created owner-only (`0600`), capped at 512 KB, and mirrored to Unified Logging with private redaction. Caption text is never logged unless the user explicitly sets `BENSHI_DEBUG_TRANSCRIPTS=1` in a terminal. FluidAudio's logging is pinned to warning-level and console mirroring is disabled in the app. |
| Clipboard | Written only when the user explicitly chooses **Copy Last Line**. Benshi never reads the clipboard. |
| Microphone | Never captured. `SCStreamConfiguration.captureMicrophone = false`; only system audio is requested. |
| Own audio | Excluded with `excludesCurrentProcessAudio = true`, so Benshi doesn't caption itself. |
| Screen content | Video frames are not requested or stored; capture is configured for audio only. |
| Downloads | **Allow model downloads** (Settings → Models) is a hard switch. When off, Benshi refuses to fetch missing model weights, refuses to fetch missing Apple Speech locales, and reports what is missing instead. Existing models and installed Apple locales keep working offline. |
| Model integrity | Downloaded artifacts are validated against Hugging Face content metadata (SHA-256 for LFS / git blob SHA-1) when content IDs are provided. |
| Permissions | Only Screen & System Audio Recording and Speech Recognition (for Apple SpeechAnalyzer) with usage descriptions in `Info.plist`. |

## Security engineering

- **Hardened runtime** is enabled on the ad-hoc signature (`codesign --options runtime`), with no JIT or unsigned executable memory.
- **Pinned dependency**: one third-party package, `FluidAudio` `0.18.6` (exact version). No analytics or networking code beyond the model downloader.
- **Stable signing requirement**: signed with `designated => identifier "com.aalhadsawane.benshi"` so Screen Recording TCC survives local rebuilds.
- **Bounded memory**: transcript tails passed to the formatter are bounded, and the log file is size-capped.
- **No dynamic code loading** from downloaded models beyond Core ML model compilation handled by macOS.

## Local-development build caveats

The build produced by `scripts/bundle.sh` is intended for local development on this Mac:

- It is **ad-hoc signed**, not Developer ID signed or notarized.
- It is **not App Sandboxed**. A sandboxed build cannot read the existing model cache at `~/Library/Application Support/FluidAudio/Models` or preserve the current Screen Recording grant location without migrating data into a container.
- It has no auto-update mechanism.

Before a public binary distribution:

1. Sign with a **Developer ID Application** identity and **notarize + staple** the app.
2. Enable **App Sandbox**. Move logs and logs/model cache into the container (or mirror/import the existing cache on first run). Add only the entitlements needed for capture and, if downloads remain reachable from the sandboxed app, outgoing network client access.
3. Consider a model mirror/signing story for the download manifest.
4. Publish source under the repository license and keep `FluidAudio` pinned/updated deliberately.

## Reporting

Please report security or privacy issues privately via GitHub's **Report a vulnerability** (Security → Advisories) on [aalhadsawane/benshi](https://github.com/aalhadsawane/benshi), or reach out to the maintainer directly. Include the version/commit and reproduction steps. Please don't open a public issue for an unfixed vulnerability.
