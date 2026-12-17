<div align="center">

# Benshi

### Live captions for anything your Mac plays.

Fully on-device. Pick your own speech model. No account, no cloud, no tracking.

[Install](#install) · [Models](#pick-your-model) · [Contributing](CONTRIBUTING.md)

</div>

![Benshi's floating caption bar showing live captions over a video](docs/screenshots/caption-bar.png)

## Subtitles for everything you watch

Turn on a YouTube video, a movie, a lecture, a live stream, a call, or a game — if your Mac can play it, Benshi captions it in a sleek frosted bar right over your screen.

Unlike Apple's Live Captions, Benshi lets **you pick the speech model**: fastest English, eight-language streaming, automatic 14-language detection, or a zero-download model built into macOS. Choose whichever fits the moment.

## Install

**Needs:** Apple silicon Mac (M1 or newer), macOS 26 (Tahoe) or later.

### Homebrew (recommended)

```bash
brew tap aalhadsawane/benshi
brew trust aalhadsawane/benshi   # once on Homebrew 7+; older versions can skip
brew install --cask benshi
```

### Direct download

[Download the latest release](https://github.com/aalhadsawane/benshi/releases/latest), unzip `Benshi.zip`, and drag `Benshi.app` into Applications.

**First launch:** Benshi is free and open source and isn't notarized by Apple, so macOS asks you to approve it once. Open **System Settings → Privacy & Security → Open Anyway**, then open Benshi, press **Start**, and allow **Screen & System Audio Recording**. You only do this once.

## Why Benshi over Apple Live Captions

| | Apple Live Captions | Benshi |
|---|---|---|
| **Speech model** | Apple's built-in model only | **Pick from five**, including Apple's built-in SpeechAnalyzer or downloadable models |
| **Languages & accuracy** | One fixed setup | Fast English, multilingual streaming, or auto-detected 14-language captions |
| **Look** | Apple's style | Font, size, weight, colors, glass tint, corner radius, width, 2–3 lines, position |
| **Controls** | Where macOS puts it | Floating bar with **Start/Stop, Move, Settings, Close** — drag it anywhere and it remembers |
| **Offline switch** | System-managed | Download once, then turn **Allow model downloads** off for a fully offline app |

## Pick your model

| Model | Languages | Best for | Download |
|---|---|---|---|
| **Parakeet EOU 120M** | English | Fastest everyday captions | ~210 MB |
| **Nemotron Streaming 0.6B** | English | More accurate English | ~600 MB |
| **Nemotron Streaming Multilingual 0.6B** | 8 languages | Streaming in EN, ES, FR, IT, PT, DE, ZH, JA | ~600 MB |
| **Cohere Transcribe 2.0 Nano** | 14 languages, auto-detected | Best accuracy + automatic language switching | ~515 MB |
| **Apple SpeechAnalyzer** | 10 languages · 30 locales | Zero download, built into macOS | **Built in** |

Switch models in **Settings → Models** whenever captions are paused. Downloadable models are downloaded once; Apple SpeechAnalyzer works out of the box.

## Small bar. Big control.

- **Everything on the bar:** Start/Stop, **Move**, Settings, and Close.
- **Drag the Move pill** anywhere — the bar remembers where you left it.
- **Apple Live Captions style, made yours:** 2–3 left-aligned lines with the newest line pinned to the bottom, plus a live preview in Settings.
- **Private by design:** audio and captions stay on your Mac and are never saved. No microphone, no accounts, no telemetry, no tracking. See [SECURITY.md](SECURITY.md) for details.

![Benshi Settings showing the Privacy switch and model manager](docs/screenshots/settings-models.png)

## Good to know

- Some DRM-protected players block system audio capture; YouTube, browsers, video players, calls and games generally work.
- Turning **Allow model downloads** off means no network requests at all — installed models keep working.

## Contributing

Open source under the [MIT License](LICENSE). Bug reports, new models, UI ideas, docs and testing are all welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).
