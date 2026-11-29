# Whispers

Whispers is a personal, local-first voice-to-text tool. It gives you a press-and-hold dictation flow on Mac, plus a small companion you can add to your iPhone home screen. It has no account, subscription, cloud transcription API, or usage meter.

## What works in this first version

- **Mac:** a menu bar app with Fn press-and-hold recording, an Option-Control-Space fallback, on-device Apple Speech recognition, automatic paste into the focused app, and Natural, Email, Casual, and Clean Up modes.
- **Phone:** an installable web app for dictating into the editor with the iPhone keyboard microphone, applying the same writing modes, copying/sharing the result, and keeping a personal vocabulary list on-device. If the browser supports Web Speech, it also offers an in-page dictation button.
- **Personal vocabulary:** add a correction such as “whisper flow” → “Wispr Flow”. Corrections stay local and can be imported/exported as JSON for moving between devices.
- **Offline use:** the phone app caches its interface after the first visit. Dictation on iPhone uses Apple's keyboard dictation; all formatting and vocabulary replacement then happen in the page.

The formatter is deliberately local and predictable. It removes a few common fillers, fixes spacing and sentence punctuation, applies your corrections, and uses a small mode-specific rewrite. It does not call an AI service, so it will not invent missing meaning or match a cloud editor's full rewriting quality.

## Mac setup

Requires macOS 14 or later and the full macOS SDK from Xcode (or a matching Swift toolchain). From this folder:

```sh
./scripts/package-mac.sh
open dist/Whispers.app
```

Allow Microphone and Speech Recognition when macOS asks. For the global Fn shortcut and automatic paste, open **System Settings → Privacy & Security** and allow Whispers under **Input Monitoring** and **Accessibility**. If Fn is intercepted by macOS or another app, use **Option-Control-Space** while Whispers is running. You can also open the menu bar item and start/finish dictation manually.

Apple's on-device speech recognition is available only for supported language/device combinations and after the OS has downloaded the required recognition resources. Whispers refuses to send audio to a server when on-device recognition is unavailable. The app bundle from the script is ad-hoc signed for local use; distribution to other Macs would need Developer ID signing and notarization.

## iPhone setup

The `mobile/` folder is a static PWA. It needs to be served from HTTPS to install on iPhone. The simplest private route is to serve it from your Mac and make it available only to your Tailscale devices:

1. In one Terminal window, run `python3 -m http.server 8765 --directory mobile` from this repository.
2. In another, run `tailscale serve 8765` and follow the URL/status it prints. Tailscale Serve provides a private HTTPS address to devices on your tailnet; keep the phone signed in to the same tailnet.
3. Open that HTTPS address in iPhone Safari and choose **Share → Add to Home Screen**.
4. Tap the writing area and dictate with the microphone on the iPhone keyboard. Choose a mode, then tap **Format my words** and Copy or Share the result.

The phone companion currently works as a personal dictation editor; it cannot type directly into other iPhone apps as a custom keyboard. A native iOS app or keyboard extension would need a separate signed Xcode project and additional iOS permissions. The PWA keeps your vocabulary in that browser's local storage. Use **Export vocabulary** on one device and **Import JSON** on another to copy it.

If you use a different private HTTPS host, serve the contents of `mobile/` as static files. No server-side code is needed.

## Personal vocabulary data

Export produces JSON shaped like this:

```json
{
  "format": "whispers-vocabulary",
  "version": 1,
  "corrections": [
    { "heard": "whisper flow", "preferred": "Wispr Flow" }
  ]
}
```

Import also accepts `vocabulary`, `from`/`to`, and `source`/`target` field names. If Wispr Flow offers you an export, keep a copy of the original file and import it here; Whispers does not access the other app's private data or account.

## Project layout

- `Sources/Whispers/` — macOS menu bar app and dictation flow
- `Sources/WhispersCore/` — formatter and vocabulary model
- `mobile/` — offline-capable phone companion
- `scripts/package-mac.sh` — builds a local `.app` bundle

## Privacy

Mac speech recognition is configured for on-device processing. The PWA stores settings and vocabulary in browser local storage and uses the browser's native dictation input. No analytics, server, or external AI endpoint is included. Do not use the Mac app on a device where microphone access or accessibility permissions are not appropriate.

## License

MIT. See [LICENSE](LICENSE).
