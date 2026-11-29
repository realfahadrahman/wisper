import SwiftUI

@main
struct WhispersApp: App {
    @StateObject private var dictation = DictationController()

    var body: some Scene {
        MenuBarExtra("Whispers", systemImage: dictation.isRecording ? "waveform.circle.fill" : "waveform") {
            MenuBarView(controller: dictation)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(controller: dictation)
        }
    }
}
