# Wisper project handoff

Last updated: 2026-11-29

## Goal

Build a free, local-first dictation tool for Fahad's everyday speech input, especially voice prompts for AI and terminal agents. The main target is macOS with hold-Fn dictation. A phone companion should make speech-to-text convenient on iPhone. Learn personal names and technical vocabulary over time. This project is a clean-room implementation; it does not copy Wispr Flow's proprietary code or require a paid service.

## Repository and working state

- Public GitHub repository: <https://github.com/realfahadrahman/wisper>
- Local checkout used in this environment: `/Users/fahadrahman/git/whisper` (folder name differs from the GitHub repository name).
- Default branch: `main`; remote `origin` points to the public repository above.
- Current source baseline before the research note: commit `563785c` (`Fix audio tap actor isolation crash`).
- The Mac app was packaged and launched from `/Users/fahadrahman/Applications/Wisper.app` on 2026-11-29. This is a record of the previous session, not a check that it remains installed or running.
- No Wispr Flow vocabulary export has been provided yet. When available, inspect its format and import it locally; do not commit personal vocabulary to this public repository.

## What is implemented

### macOS app

- Swift 6 menu bar app with a visible control window and Dock icon, minimum macOS 14, package executable/product `Wisper`.
- Dictation uses Apple's Speech and AVFoundation APIs with an `en-US` recognizer. It requires on-device recognition and declines to record if that mode is unavailable.
- Global Fn press/release detection; Option-Control-Space fallback; menu/window controls to start/stop. The current monitor observes Fn modifier changes; it has not yet adopted the more defensive keycode/state handling used by mature alternatives.
- Natural, Email, Casual, and Clean modes with basic local cleanup and vocabulary corrections. These are deterministic formatting rules, not generative rewriting.
- Optional automatic paste into the focused app; mode, vocabulary, and paste preference are stored in macOS `UserDefaults`.
- Vocabulary JSON import/export is in Settings.
- Packaging script creates an ad-hoc signed `dist/Wisper.app`; this is for local use, not a notarized public download.
- Speech and microphone permission callbacks are bridged through async continuations to return safely to the main actor. A previous build crashed when macOS delivered the Speech authorization response on a background queue.
- The audio input tap now runs in a nonisolated callback. A subsequent crash report showed the audio engine calling the tap on its real-time queue while Swift 6 actor checks expected the main actor.

### Phone companion

- Static PWA source under `mobile/`, intended for iPhone Safari / Add to Home Screen.
- Formatting modes, local browser vocabulary, JSON import/export, copy/share, service-worker caching.
- Dictation uses iOS keyboard dictation, or the browser Web Speech API when available. Wisper does not provide an iOS keyboard extension, so it cannot insert text directly into other apps.
- Vocabulary stays separate on Mac and phone unless manually exported/imported.

## Build and launch the Mac app

From the local checkout on a Mac with Xcode Command Line Tools / Swift 6:

```sh
cd /Users/fahadrahman/git/whisper
./scripts/package-mac.sh
mkdir -p "$HOME/Applications"
ditto dist/Wisper.app "$HOME/Applications/Wisper.app"
open "$HOME/Applications/Wisper.app"
```

Grant Microphone and Speech Recognition permissions on first use. Enable Wisper under **System Settings → Privacy & Security → Input Monitoring** for global Fn observation and **Accessibility** for synthetic paste events if macOS requests it. In the menu bar, select a mode, focus a text field, hold Fn while speaking, then release. If Fn is intercepted, use Option-Control-Space or the menu controls.

## Run the phone companion privately

Serve the static folder on the Mac:

```sh
cd /Users/fahadrahman/git/whisper
python3 -m http.server --bind 127.0.0.1 8765 --directory mobile
```

In another Terminal window run `tailscale serve 8765`, then open its HTTPS URL in iPhone Safari and use **Share → Add to Home Screen**. The Mac and phone need to be connected to the same Tailscale network. Stop the web server with Ctrl-C when finished.

## Cost and privacy boundaries

- There is no Wisper subscription, account, usage cap, AI service, or Wisper backend.
- Mac audio is submitted to Apple's on-device recognizer only. It depends on macOS language/resource availability; the app currently hardcodes English (US).
- Phone speech recognition is supplied by iOS or the browser. Audio handling is governed by those platform services and settings; do not promise that phone audio is processed locally.
- Do not commit personal vocabulary exports, recordings, or transcripts to this public repository.

## Known limitations and next work

1. First priority: verify the installed build with one short dictation in a plain text field. The two supplied crash reports (03:38:41 and 03:39:02) were before commit `563785c`, which fixes the audio tap actor-isolation crash. Confirm whether a fresh crash occurs, whether the transcript is accurate, and which app receives the paste. The user reported unexpected or possibly misdirected output; this is not yet diagnosed.
2. Improve resilience around permission denial/revocation and unavailable microphone/input devices. The app currently keeps a single partial transcript and treats recognition completion/error simply.
3. Expand language selection and check on-device availability per locale rather than hardcoding `en-US`.
4. Improve formatter behavior and configurable vocabulary rules; current modes only perform basic predictable cleanup.
5. Decide whether to host the phone PWA on a public HTTPS host or retain Tailscale-only private access. If hosted publicly, document the hosting and service-worker update path.
6. Add a straightforward downloadable Mac release only after signing/notarization and release automation are set up.
7. Read [RESEARCH.md](RESEARCH.md) before making speech-engine or paste-delivery changes; it records product research and implementation patterns.
8. Revisit naming residue: source directory and Swift library target intentionally remain `Whispers` / `WhispersCore`; the app, bundle, repository and user-facing UI are `Wisper`.

## Working conventions

- The user requested direct implementation rather than spec-driven development.
- Make changes in this checkout, build/package the Mac app when changing Swift or packaging, commit to `main`, and push to `origin` when requested or necessary to keep the requested GitHub project current.
- Keep private user vocabulary and audio out of commits. Summarize what changed and the exact next action at the end of each work session.
