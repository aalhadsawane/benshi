# Security & Privacy — Benshi

Benshi is a local, on-device live captions app for macOS. This document describes what it guarantees, what it touches, and what remains before distributing a public build.

## Privacy guarantees

| Area | What Benshi does |
|---|---|
| Audio | System audio is captured in memory (16 kHz mono PCM) and streamed to the on-device engine. Audio is **never written to disk** and is discarded on Stop. |
| Network | **No uploads, no telemetry, no analytics, no crash-reporting SDKs.** Network access is used only to download missing models from `https://huggingface.co` and, for Apple SpeechAnalyzer, Apple's system-managed speech assets. The app pins FluidAudio's registry URL to `https://huggingface.co` and clears shell `HF_TOKEN` / `HUGGING_FACE_HUB_TOKEN` / `HUGGINGFACEHUB_API_TOKEN` variables at launch, so shell tokens and registry overrides are never used. |
| Transcripts | Kept in memory for the caption bar and for the Settings live preview. Not saved to a transcript history or disk. |
| Logs | `~/Library/Logs/Benshi.log` is metadata-only (start/stop, model selected, prepare status, permission/capture errors). It is created owner-only (`0600`), capped at 512 KB, and mirrored to Unified Logging with private redaction. Caption text is never logged unless the user explicitly sets `BENSHI_DEBUG_TRANSCRIPTS=1` in a terminal. FluidAudio's logging is pinned to warning-level and console mirroring is disabled in the app. |
| Clipboard | Written only when the user explicitly chooses **Copy Last Line**. Benshi never reads the clipboard. |
| Microphone | Never captured. `SCStreamConfiguration.captureMicrophone = false`; only system audio is requested. |
| Own audio | Excluded with `excludesCurrentProcessAudio = true`, so Benshi doesn't caption itself. |
| Screen content | Video frames are not requested or stored; capture is configured for audio only. |
| Downloads | **Allow model downloads** (Settings → Models) is a hard switch. When off, Benshi refuses to fetch missing model weights, refuses to fetch missing Apple Speech locales, and reports what is missing instead. Existing models and installed Apple locales keep working offline. |
| Model integrity | Downloaded artifacts are validated against Hugging Face content metadata (SHA-256 for LFS / git blob SHA-1) when content IDs are provided. Models are fetched from fixed public Hugging Face repositories over TLS; upstream repo content and Hugging Face metadata remain part of the trust boundary. |
| Permissions | Only Screen & System Audio Recording and Speech Recognition (for Apple SpeechAnalyzer) with usage descriptions in `Info.plist`. |

## Security engineering

- **Hardened runtime** is enabled on the ad-hoc signature (`codesign --options runtime`), with no JIT or unsigned executable memory.
- **Pinned dependency**: one third-party package, `FluidAudio` `0.18.6` (exact version, no transitive package dependencies). Its library target has no process-spawning or dynamic-loading calls; the `Process` uses in its checkout are only in FluidAudio's separate CLI/benchmark target, which Benshi does not link. No analytics or networking code beyond the model downloader.
- **Stable signing requirement**: local builds are signed with `designated => identifier "com.aalhadsawane.benshi"` so Screen Recording TCC survives rebuilds.
- **Bounded memory**: transcript tails passed to the formatter are bounded, and the log file is size-capped.
- **No dynamic code loading** from downloaded models beyond Core ML model compilation handled by macOS.
- **Bundle hygiene checked**: no world-writable files, no setuid/setgid binaries, no embedded frameworks or dylibs, no entitlements; links only system frameworks and libraries. Only the hardened-runtime executable and `Info.plist` are inside `Benshi.app`.

## Audit notes (December 2026)

- Re-ran the privacy audit after the v0.3 live-control-bar work: fixed transcript logging, added the offline download guard, disabled microphone capture, pinned logging levels, locked the download registry and cleared shell HF tokens in the app.
- Ran a live session with model downloads turned off: `lsof -i` on the Benshi PID showed **no network sockets**, no audio or caption-text files were opened for writing, the window stayed in live-caption state, and `Benshi.log` remained metadata-only at `0600`.
- Verified `codesign` reports `adhoc,runtime`, `codesign --verify --deep --strict` passes, the app has empty entitlements, no world-writable or setuid files, and `spctl` rejects the ad-hoc build as expected until it is Developer ID signed and notarized.
- Checked repository contents and history for committed secrets/tokens: none found. `.gitignore` excludes build output (`dist/`, `.build/`).
- Known residuals: the public build is not notarized by maintainer choice (first-launch approval documented in README/cask) and is not App Sandboxed; FluidAudio's Hugging Face tree handling trusts file paths/metadata returned by Hugging Face over TLS; upstream model repo revisions are controlled by FluidAudio.
- v0.4.0 release: ad-hoc hardened-runtime `Benshi.zip` published on GitHub Releases, SHA-256 pinned in the audited `aalhadsawane/homebrew-benshi` tap; README documents Homebrew install including the one-time `brew trust` step on Homebrew 7+ and the one-time macOS first-launch approval.

## Current distribution (GitHub Releases + Homebrew tap)

Benshi is distributed free as an un-notarized open-source app. Releases are published on GitHub Releases and installed through the `aalhadsawane/homebrew-benshi` tap.

- **Signing:** ad-hoc signed with the hardened runtime. It is **not Developer ID signed and not notarized** — the project intentionally skips the paid Apple Developer Program fee. macOS therefore asks users to approve the first launch once in **System Settings → Privacy & Security → Open Anyway**; the README, Homebrew cask caveats and release notes explain this. Users who prefer can verify the source or build locally.
- **Integrity:** `scripts/package.sh` builds `dist/Benshi.zip` and prints its SHA-256; the release zip checksum is pinned in `Casks/benshi.rb` and verified by Homebrew (`brew fetch --cask benshi`). The tap is audited and style-checked (`brew audit --cask --online`, `brew style`) and its cask prints a one-time first-launch caveat.
- **Sandbox:** the distributed build is **not App Sandboxed**. A sandboxed build cannot read the existing model cache at `~/Library/Application Support/FluidAudio/Models` without migrating it into a container.
- **Updates:** there is no auto-update mechanism; users update through Homebrew or by downloading a newer release.

If the project later gains funding or joins the Apple Developer Program, the hardening path is:

1. Sign with a **Developer ID Application** certificate, **notarize + staple** with `./scripts/release.sh`, and confirm `spctl -a -vvv -t install dist/Benshi.app` accepts.
2. Enable **App Sandbox** and move logs/model cache into the container (or import the existing cache on first run), keeping only the entitlements needed for capture and model downloads.
3. Consider a model mirror/signing story for the download manifest, and validate that tree paths returned by the model registry stay inside the cache directory.
4. Keep `FluidAudio` pinned and updated deliberately; review upstream repo revisions before rebuilding model caches.

## Reporting

Please report security or privacy issues privately via GitHub's **Report a vulnerability** (Security → Advisories) on [aalhadsawane/benshi](https://github.com/aalhadsawane/benshi), or reach out to the maintainer directly. Include the version/commit and reproduction steps. Please don't open a public issue for an unfixed vulnerability.
