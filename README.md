<div align="center">

# Benshi

### Live captions for anything your Mac plays.

Fully on-device. Pick your own speech model. No account, no cloud, no tracking.

[Install](#install) · [Models](#pick-the-model-that-fits-the-moment) · [Contributing](CONTRIBUTING.md)

</div>

![Benshi's floating caption bar showing live captions over a video](docs/screenshots/caption-bar.png)

## Subtitles for everything you watch

Turn on a YouTube video, a movie, a lecture, a live stream, a call, or a game — if your Mac can play it, Benshi captions it. Captions float right over your screen in a sleek frosted bar, so you never have to look away.

And unlike Apple's built-in Live Captions, Benshi lets **you choose the speech model**. Want the fastest English captions, support for eight languages, automatic detection across fourteen, or a zero-download model built into macOS? Pick whichever fits the moment.

## Why Benshi over Apple Live Captions

Apple's Live Captions is great if you want the system default. Benshi keeps everything on-device and gives you the controls Apple doesn't:

| | Apple Live Captions | Benshi |
|---|---|---|
| **Speech model** | Apple's built-in model only | **Your choice of five**, including Apple's own SpeechAnalyzer or downloadable models |
| **Languages & accuracy** | One fixed setup | Fast English, multilingual streaming, or automatic 14-language detection |
| **Look & feel** | Apple's style | Font, size, weight, colors, glass tint, corner radius, panel width, 2–3 lines and screen position |
| **Moving & controlling** | Where macOS places it | A floating bar with **Start/Stop, Move, Settings and Close** — drag it anywhere and it remembers |
| **Network control** | System-managed | Download once, then turn **Allow model downloads** off for a completely offline app |
| **Privacy** | On-device | On-device, no telemetry, no audio or captions stored |

## Pick the model that fits the moment

| Model | Languages | Best for | Download |
|---|---|---|---|
| **Parakeet EOU 120M** | English | Fastest everyday captions | ~210 MB |
| **Nemotron Streaming 0.6B** | English | A step up in accuracy | ~600 MB |
| **Nemotron Streaming Multilingual 0.6B** | English · Spanish · French · Italian · Portuguese · German · Chinese · Japanese | Streaming captions in eight languages | ~600 MB per language group |
| **Cohere Transcribe 2.0 Nano** | 14 languages, auto-detected | Best accuracy and automatic language switching | ~515 MB |
| **Apple SpeechAnalyzer** | 10 languages · 30 locales | Zero download, built into macOS | **Built in** |

Download a model once in **Settings → Models** and switch whenever captions are paused. Apple SpeechAnalyzer is ready out of the box with no download at all.

## Small bar. Big control.

- **Everything is on the bar:** press **Start** / **Stop**, grab the **Move** pill, open **Settings**, or hit **✕** to close — no hunting through menus.
- **Put it where you want:** drag the **Move** pill and the bar follows you, then remembers its position next time. Snap back to a preset spot in Settings → Layout.
- **Apple Live Captions, made yours:** two or three left-aligned lines, newest line pinned to the bottom, and a stable trailing word while speech is still being recognized.
- **Make it look how you like:** choose the font, weight and size; pick from color presets or any custom color; adjust the frosted glass tint, corner radius, panel width, line count and screen position.
- **See it before you commit:** the Settings window shows a live preview using your real style — and your live captions while they're running.
- **Start from anywhere:** the menu bar icon and the Settings sidebar can both start and stop captions too.

## Private by design

- **Nothing leaves your Mac.** No accounts, no cloud, no telemetry, no analytics and no crash-reporting SDKs.
- **It listens to what your Mac plays — not your microphone.** Benshi never captures microphone audio and excludes its own sound.
- **Nothing is stored.** Audio stays in memory, is never written to disk and disappears when you stop. Captions aren't saved to a history or logged.
- **You control the network.** Network access is only for downloading missing models from Hugging Face and Apple's system speech assets. Flip **Allow model downloads** off and Benshi makes no network requests at all — installed models keep working.

Want the full details? [SECURITY.md](SECURITY.md) has the complete privacy guarantees and security notes.

![Benshi Settings showing the Privacy switch and model manager](docs/screenshots/settings-models.png)

## Install

**Requirements:** An Apple silicon Mac (M1 or newer) running macOS 26 (Tahoe) or later.

### Homebrew (recommended)

```bash
brew tap aalhadsawane/benshi
brew trust aalhadsawane/benshi   # one-time on Homebrew 7+; older versions can skip
brew install --cask benshi
```

### Download directly

[Download the latest Benshi release](https://github.com/aalhadsawane/benshi/releases/latest), unzip `Benshi.zip`, and drag `Benshi.app` into your Applications folder.

### First launch

Benshi is free and open source, so it isn't notarized by Apple (which requires a paid developer account). The first time you open it, macOS will ask you to confirm:

1. Open Benshi from Applications. If macOS says it can't verify the app, click **Done**.
2. Open **System Settings → Privacy & Security**, scroll down to Security, click **Open Anyway**, and confirm.
3. Click **Start** in the caption bar. When macOS asks, allow **Screen & System Audio Recording** — then play something and watch the captions appear.

You only need to do this once. Benshi works the same whether installed with Homebrew or downloaded directly.

## How to use Benshi

1. Launch Benshi — the control bar appears at the bottom of your screen.
2. Hit **Start** and play a video, movie, call or anything with audio.
3. Drag the **Move** pill to put the bar wherever you like.
4. Click the **slider icon** to open Settings: customize how captions look, choose a model, manage downloads, or switch model downloads off.
5. Click **✕** on the bar to close it and stop captioning. Bring it back anytime from the menu bar icon → **Show Captions Bar**.

## FAQ

**Does Benshi record my screen, microphone, or audio?**
No. It captures only what your Mac is playing back, keeps audio in memory while captions are running, and discards it when you stop. It never captures your microphone, video frames, or your own audio, and it doesn't store audio or captions on disk.

**Does it need the internet?**
Only to download a model the first time (and for Apple's optional non-English speech assets). After that Benshi works fully offline. Turn **Allow model downloads** off in Settings → Models to stop all network access.

**What Mac do I need?**
An Apple silicon Mac (M1 or newer) running macOS 26 (Tahoe) or later.

**Why does macOS warn me the first time I open Benshi?**
Apple charges a yearly developer fee to notarize apps. Benshi is a free open-source project, so it skips that cost. Approving it once in **System Settings → Privacy & Security → Open Anyway** lets macOS know you trust it.

**Why choose Benshi over Apple Live Captions?**
Both run on-device. Benshi's big difference is **model choice** — use Apple's built-in SpeechAnalyzer with zero download, or pick a different model for your language, accuracy needs, and Mac. Plus you get full control over how captions look and where they sit, right from the bar.

**Will it work with streaming services?**
Benshi works with most audio on your Mac, including YouTube, video players, browsers, calls and games. Some DRM-protected players block all apps from capturing their system audio.

**Something isn't working. How do I report it or help out?**
Open an issue on [GitHub](https://github.com/aalhadsawane/benshi/issues) with your macOS version, Mac, selected model and what happened. Want to contribute code, a model or docs? Start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Contributing

Benshi is open source and licensed under the [MIT License](LICENSE). Contributions of every size are welcome — bug fixes, new speech models, UI ideas, docs and testing. Read [CONTRIBUTING.md](CONTRIBUTING.md) to get set up, and please report security or privacy issues privately as described in [SECURITY.md](SECURITY.md).
