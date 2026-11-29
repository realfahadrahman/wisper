# Wisper

Wisper is a local-first voice dictation app for Mac, with a phone companion. There is no subscription, account, per-minute charge, or usage cap. Mac speech recognition currently requests English (US) using Apple's on-device Speech framework when the system supports it.

## Mac: install and start dictating

Requires macOS 14 or later. From this repository folder, run:

```sh
./scripts/package-mac.sh
mkdir -p "$HOME/Applications"
ditto dist/Wisper.app "$HOME/Applications/Wisper.app"
open "$HOME/Applications/Wisper.app"
```

On first launch, allow **Microphone** and **Speech Recognition**. For hold-Fn recording and automatic paste, add Wisper under **System Settings → Privacy & Security → Input Monitoring** and **Accessibility**. These two permissions let Wisper watch the Fn key and paste finished text into the focused app.

Wisper opens a small control window and also adds a waveform icon to the menu bar. Choose a writing mode in either place. Then focus any text field, hold **Fn**, speak, and release **Fn** to format and paste. If Fn is intercepted by macOS, use **Option-Control-Space**; you can also start and finish from the controls.

The four modes are:

- **Natural** for AI prompts and notes
- **Email** for a simple greeting/body/sign-off layout
- **Casual** for relaxed messages
- **Clean Up** for punctuation and spacing while retaining your phrasing

Wisper does not call an AI service. Cleanup is deliberately small and predictable; it removes a few fillers, fixes punctuation, and applies your personal vocabulary corrections. It does not rewrite like a large language model.

### Cost and privacy

There is no recurring cost or usage limit. Transcription is on-device when macOS supports the language and has the speech resources available. If on-device recognition is unavailable, Wisper refuses to send your audio to a server. On-device recognition availability depends on macOS, language, and downloaded system resources.

## iPhone companion

The `mobile/` folder is a free static web app. It formats text on your phone and keeps vocabulary in that browser's local storage. On iPhone, tap the text area and use the microphone on the iOS keyboard, choose a writing mode, then tap **Format my words** and Copy or Share. Dictation is provided by iOS or the browser; its audio handling follows Apple's/browser's own privacy behavior and is outside Wisper's control.

To add it to the Home Screen, serve `mobile/` over HTTPS. For a private link restricted to your Tailscale network, run:

```sh
python3 -m http.server --bind 127.0.0.1 8765 --directory mobile
```

In another Terminal window, run `tailscale serve 8765`, open the HTTPS URL it prints in iPhone Safari, then choose **Share → Add to Home Screen**. Keep the phone and Mac connected to the same Tailscale network. After the first visit, the interface works offline.

The phone companion is a dictation editor, not an iOS keyboard extension. It cannot insert text directly into other iPhone apps. Use **Export vocabulary** on one device and **Import JSON** on another to copy corrections between the Mac and phone. The export/import format supports `heard`/`preferred`, `from`/`to`, and `source`/`target` pairs.

## Personal vocabulary

Add corrections for names, products, and technical terms (for example, “wisper flow” → “Wisper Flow”). The Mac app stores its list locally; the phone stores its list in the browser. Vocabulary does not sync automatically between devices.

```json
{
  "format": "wisper-vocabulary",
  "version": 1,
  "corrections": [
    { "heard": "whisper flow", "preferred": "Wispr Flow" }
  ]
}
```

## Development

Requires macOS 14 or later and Swift 6. Build and package the local Mac app with:

```sh
./scripts/package-mac.sh
```

The script creates `dist/Wisper.app`, ad-hoc signed for local use. Sharing the app outside your Mac would require Developer ID signing and notarization.

## Privacy

Mac transcription requires on-device recognition and Wisper does not upload recorded audio. The phone app stores its vocabulary locally and has no Wisper account or backend. Dictation on the phone comes from iOS or the browser speech service; review that platform's settings and privacy policy for how it processes audio. There is no Wisper analytics or AI endpoint.

## Project handoff

See [docs/HANDOFF.md](docs/HANDOFF.md) for the current implementation, setup, known limitations, and next-work checklist. [docs/RESEARCH.md](docs/RESEARCH.md) summarizes public Wispr Flow behavior and implementation patterns from open-source alternatives.

## License

MIT. See [LICENSE](LICENSE).
