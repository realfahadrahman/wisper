import AppKit
import AVFoundation
import Combine
import Speech
import SwiftUI
import WhispersCore

@MainActor
final class DictationController: ObservableObject {
    @Published var isRecording = false
    @Published var status = "Hold Fn to dictate"
    @Published var lastText = ""
    @Published var mode: WritingMode = .natural { didSet { save() } }
    @Published var corrections: [VocabularyCorrection] = [] { didSet { save() } }
    @Published var autoPaste = true { didSet { save() } }

    private let defaults = UserDefaults.standard
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var hotkeyMonitor: Any?
    private var shortcutMonitor: Any?
    private var wasFunctionDown = false
    private var permissionsGranted = false
    private var accessRequestInFlight = false
    private var recordingRequested = false

    init() {
        if let raw = defaults.string(forKey: "mode"), let saved = WritingMode(rawValue: raw) { mode = saved }
        if let data = defaults.data(forKey: "corrections"), let saved = try? JSONDecoder().decode([VocabularyCorrection].self, from: data) { corrections = saved }
        autoPaste = defaults.object(forKey: "autoPaste") as? Bool ?? true
        installHotkeyMonitor()
    }

    func requestAccess() {
        guard !accessRequestInFlight else { return }
        accessRequestInFlight = true
        Task { [weak self] in
            let speechStatus = await Self.requestSpeechAuthorization()
            let microphoneGranted = await Self.requestMicrophonePermission()
            guard let self else { return }
            self.accessRequestInFlight = false
            self.permissionsGranted = speechStatus == .authorized && microphoneGranted
            if self.permissionsGranted {
                self.status = "Ready — hold Fn to dictate"
                if self.recordingRequested {
                    self.recordingRequested = false
                    self.beginRecording()
                }
            } else {
                self.recordingRequested = false
                self.status = "Allow Speech Recognition and Microphone in System Settings"
            }
        }
    }

    nonisolated private static func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    nonisolated private static func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    func addCorrection(heard: String, preferred: String) {
        guard !heard.trimmingCharacters(in: .whitespaces).isEmpty,
              !preferred.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        corrections.append(VocabularyCorrection(heard: heard, preferred: preferred))
    }

    func vocabularyJSON() -> String {
        let payload: [String: Any] = [
            "format": "wisper-vocabulary",
            "version": 1,
            "corrections": corrections.map { ["heard": $0.heard, "preferred": $0.preferred] }
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    @discardableResult
    func importVocabulary(_ json: String) -> Int {
        guard let data = json.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) else { return 0 }
        let rows: [[String: Any]]
        if let array = root as? [[String: Any]] {
            rows = array
        } else if let object = root as? [String: Any],
                  let values = (object["corrections"] ?? object["vocabulary"] ?? object["words"]) as? [[String: Any]] {
            rows = values
        } else {
            return 0
        }
        let imported = rows.compactMap { row -> VocabularyCorrection? in
            let heard = (row["heard"] ?? row["from"] ?? row["source"]) as? String
            let preferred = (row["preferred"] ?? row["to"] ?? row["target"]) as? String
            guard let heard, let preferred, !heard.isEmpty, !preferred.isEmpty else { return nil }
            return VocabularyCorrection(heard: heard, preferred: preferred)
        }
        corrections.append(contentsOf: imported)
        return imported.count
    }

    func removeCorrections(at offsets: IndexSet) { corrections.remove(atOffsets: offsets) }

    private func save() {
        defaults.set(mode.rawValue, forKey: "mode")
        defaults.set(autoPaste, forKey: "autoPaste")
        if let data = try? JSONEncoder().encode(corrections) { defaults.set(data, forKey: "corrections") }
    }

    private func installHotkeyMonitor() {
        hotkeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            let isDown = event.modifierFlags.contains(.function)
            Task { @MainActor in
                guard let self else { return }
                if isDown && !self.wasFunctionDown { self.startRecording() }
                if !isDown && self.wasFunctionDown { self.stopRecording() }
                self.wasFunctionDown = isDown
            }
        }
        shortcutMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 49, event.modifierFlags.contains([.control, .option]) else { return }
            Task { @MainActor in self?.toggleRecording() }
        }
    }

    private func startRecording() {
        guard !isRecording else { return }
        guard permissionsGranted else {
            recordingRequested = true
            status = "Waiting for microphone and speech access…"
            requestAccess()
            return
        }
        beginRecording()
    }

    private func beginRecording() {
        guard !isRecording else { return }
        guard let recognizer, recognizer.isAvailable else { status = "Speech recognition is unavailable"; return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        } else {
            status = "On-device English recognition is unavailable on this Mac"
            return
        }
        request.contextualStrings = corrections.map(\.preferred)
        recognitionRequest = request
        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        Self.installAudioTap(on: input, request: request, format: format)
        do {
            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true
            status = "Listening… release Fn to finish"
            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self else { return }
                Task { @MainActor in
                    if let result {
                        self.lastText = result.bestTranscription.formattedString
                        if result.isFinal { self.finishRecognition() }
                    }
                    if error != nil { self.finishRecognition() }
                }
            }
        } catch {
            status = "Could not start microphone: \(error.localizedDescription)"
            input.removeTap(onBus: 0)
        }
    }

    nonisolated private static func installAudioTap(
        on input: AVAudioInputNode,
        request: SFSpeechAudioBufferRecognitionRequest,
        format: AVAudioFormat
    ) {
        input.installTap(onBus: 0, bufferSize: 1_024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }

    private func stopRecording() {
        guard isRecording else { return }
        isRecording = false
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        status = "Transcribing…"
    }

    private func finishRecognition() {
        guard !isRecording else { return }
        let formatted = DictationFormatter.format(lastText, mode: mode, corrections: corrections)
        if !formatted.isEmpty {
            lastText = formatted
            if autoPaste { paste(formatted) }
            status = "Inserted — ready for another"
        } else {
            status = "No speech recognized"
        }
        recognitionTask = nil
        recognitionRequest = nil
    }

    private func paste(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        let source = CGEventSource(stateID: .hidSystemState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
