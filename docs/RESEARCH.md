# Wispr Flow and local alternatives: implementation research

Research date: 2026-11-29. This note uses public product documentation and source code; Wispr Flow's private implementation and model choices are not publicly specified in full.

## What Wispr Flow publicly documents

Wispr Flow is a speech capture, transcription, context, and text delivery product, rather than only a microphone wrapper. Its published desktop flow captures audio on-device after the shortcut is pressed, sends it to Wispr's servers over TLS, transcribes it, and discards audio after transcription unless cloud storage is enabled. The official context feature can read limited text and formatting from the focused app to improve formatting and terminology; screenshots are a separate opt-in feature. The official iPhone offering includes keyboard and shortcut entry points. See [Wispr Flow's privacy overview](https://wisprflow.ai/privacy), [security and data export documentation](https://docs.wisprflow.ai/articles/3467817258-security-and-compliance-faq), [Context Awareness](https://docs.wisprflow.ai/articles/4678293671-Context-Awareness), and [iPhone shortcuts](https://docs.wisprflow.ai/articles/1986921789-how-to-set-up-flow-shortcuts-for-iphone).

Those documents describe observable behavior, not the private source, exact ASR model, or internal rewrite architecture. We should reproduce the useful user-facing behavior with our own components and clear privacy choices, rather than claim to know or copy Wispr's internals.

## Patterns in public alternatives

### Popy — closest match to this Mac and Fn workflow

[Popy](https://github.com/anuragxxd/popy) is MIT-licensed and implements hold-Fn / double-Fn dictation. Its source uses:

- `NSEvent` local and global `.flagsChanged` monitors, checking the actual Fn key code (63), and a hold timer. It handles the macOS Fn system action and distinguishes Fn used alone from Fn combined with other keys.
- A dictation state controller and a non-activating HUD so status feedback does not steal the destination app's focus.
- A fresh audio engine per recording. Audio buffers are handed off from the capture callback and normalized to 16 kHz mono PCM.
- Apple's `SpeechAnalyzer` / `SpeechTranscriber` with an `AsyncStream` on macOS 26 and later; `whisper.cpp` is the fallback on older macOS. The Apple model assets are installed by the system as needed. Its code requests final speech segments and finalizes the stream after capture stops.
- Explicit copy/paste preferences, clipboard fallback, and clipboard restoration. The repository explains that a stable signing identity matters because ad-hoc signatures can invalidate macOS Accessibility grants after rebuilds.

The README is the product's own description and its source is inspectable at [Popy's GitHub repository](https://github.com/anuragxxd/popy). These are implementation claims made by that project; validate them on our own hardware before treating them as guarantees.

### BetterWispr — useful delivery and application structure

[BetterWispr's architecture note](https://github.com/opennookorg/betterwispr/blob/main/docs/architecture.md) separates the macOS UI/session coordinator from a shared core for capture, speech engines, storage, formatting, and integrations. It records the previously focused app before showing its status UI, then checks that destination before pasting. If the original destination is no longer safe to use, it preserves the transcript for manual copy. It offers local Apple speech, Whisper, and Parakeet providers, plus optional explicitly selected API providers.

That focus guard directly addresses a common “it went into the wrong box” failure: a dictation app should not paste blindly into whichever app happens to be frontmost at completion.

### Handy — broader cross-platform example

[Handy](https://github.com/cjpais/Handy) is an open-source desktop speech-to-text app with configurable shortcuts, post-processing hooks, and microphone/accessibility setup. Its README documents macOS Fn limitations: Fn events depend on Apple keyboards, and some shortcut mechanisms need Accessibility. This is a useful reminder to verify the hardware event and permission behavior on the actual Mac rather than infer it from a successful build.

## What this means for Wisper

Current Wisper is an early prototype, not yet a feature-equivalent replacement:

- It uses the older `SFSpeechRecognizer`, hardcodes `en-US`, and applies small regular-expression cleanup rules. It has no context-aware rewrite model.
- It listens for Fn modifier flag changes and pastes with Command-V into the currently focused app at completion. It does not yet retain and validate the original destination app.
- Its phone app is a PWA that relies on iOS/browser dictation; it is not a system keyboard extension like the Wispr Flow iPhone keyboard.
- The user's latest report described speech not behaving as expected and possibly landing in the Wispr Flow box. The exact failure (recognition quality versus paste destination) remains to be reproduced.

The user supplied crash reports at 2026-11-29 03:38:41 and 03:39:02. Both show `EXC_BREAKPOINT` from Swift's actor-isolation check inside the `AVAudioEngine` input tap on `RealtimeMessenger.mServiceQueue`. The audio callback fix was subsequently committed as `563785c`: the tap now runs in a nonisolated static helper and only appends audio to the speech request. That version builds and was installed. Those earlier reports therefore diagnose the pre-fix binary; the user still needs to confirm a fresh recording on the installed build.

## Recommended direction

1. Keep the default path free and local. On this user's M2 Mac running macOS 26, evaluate Apple's `SpeechAnalyzer` / `SpeechTranscriber` live path. Retain a downloadable local Whisper or Parakeet fallback for older macOS and languages Apple does not support. Model downloads cost disk and setup time, not a per-dictation fee.
2. Make capture a clear state machine (idle → requesting permission/preparing → recording → transcribing → delivered/error). Keep audio callbacks free of UI and main-actor work; stream buffers into an async transcription worker and finish it explicitly when the user releases Fn.
3. Use a non-activating recording HUD. Save the original focused app at recording start, verify it is still the intended destination before pasting, and otherwise leave the transcript on the clipboard with a visible recovery action.
4. Add user vocabulary as both recognizer hints where supported and local phrase replacements. Offer predictable cleanup first; optional rewriting can use a local language model or a clearly disclosed user-provided API key, never an undisclosed cloud call.
5. Keep the PWA as a useful phone editor, and treat a native iOS keyboard extension as a separate future feature. It requires an iOS app/keyboard target and explicit keyboard privacy design; a web page cannot insert text into arbitrary apps.
6. Reproduce the actual failure before broadening the app: after the fixed build, capture one short dictation in a plain text field and note the recording state, final transcript, frontmost app, and whether a new crash report appears.

No code from Popy or other alternatives was copied into Wisper as part of this research pass.
