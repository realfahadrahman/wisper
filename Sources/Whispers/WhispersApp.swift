import SwiftUI

@main
struct WisperApp: App {
    @StateObject private var dictation = DictationController()

    var body: some Scene {
        Window("Wisper", id: "main") {
            MenuBarView(controller: dictation)
        }
        .defaultSize(width: 320, height: 360)
        .windowResizability(.contentSize)

        MenuBarExtra("Wisper", systemImage: dictation.isRecording ? "waveform.circle.fill" : "waveform") {
            MenuBarView(controller: dictation)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(controller: dictation)
        }
    }
}
