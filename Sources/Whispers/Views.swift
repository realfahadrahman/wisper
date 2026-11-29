import SwiftUI
import AppKit
import WhispersCore

struct MenuBarView: View {
    @ObservedObject var controller: DictationController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: controller.isRecording ? "waveform.circle.fill" : "waveform")
                    .foregroundStyle(controller.isRecording ? .red : .accentColor)
                Text("Whispers").font(.headline)
                Spacer()
                Button("Settings…") { NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil) }
                    .buttonStyle(.link)
            }
            Text(controller.status).font(.caption).foregroundStyle(.secondary)
            Picker("Writing mode", selection: $controller.mode) {
                ForEach(WritingMode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            if !controller.lastText.isEmpty {
                Text(controller.lastText).font(.callout).lineLimit(4).textSelection(.enabled)
            }
            Button(controller.isRecording ? "Finish dictation" : "Start dictation") { controller.toggleRecording() }
                .keyboardShortcut(.space, modifiers: [])
                .frame(maxWidth: .infinity)
            Divider()
            Text("Hold Fn to dictate into the focused app.").font(.caption2).foregroundStyle(.secondary)
            Button("Quit Whispers") { NSApp.terminate(nil) }.buttonStyle(.plain).font(.caption)
        }
        .padding(16)
        .frame(width: 320)
        .onAppear { controller.requestAccess() }
    }
}

struct SettingsView: View {
    @ObservedObject var controller: DictationController
    @State private var heard = ""
    @State private var preferred = ""
    @State private var importText = ""
    @State private var vocabularyMessage = ""

    var body: some View {
        Form {
            Section("Dictation") {
                Toggle("Insert finished dictation in the focused app", isOn: $controller.autoPaste)
                Text("Hold Fn while speaking, then release to format and paste. Recognition runs on-device when macOS supports it.")
                    .font(.caption).foregroundStyle(.secondary)
                Text("If Fn or automatic paste does not work, grant Whispers Input Monitoring and Accessibility access in System Settings → Privacy & Security.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Writing mode") {
                Picker("Default mode", selection: $controller.mode) {
                    ForEach(WritingMode.allCases) { mode in
                        VStack(alignment: .leading) { Text(mode.rawValue); Text(mode.detail).font(.caption) }.tag(mode)
                    }
                }
                .pickerStyle(.radioGroup)
            }
            Section("Your vocabulary") {
                HStack {
                    TextField("Recognized as", text: $heard)
                    Image(systemName: "arrow.right")
                    TextField("Write as", text: $preferred)
                    Button("Add") {
                        controller.addCorrection(heard: heard, preferred: preferred)
                        heard = ""; preferred = ""
                    }
                    .disabled(heard.isEmpty || preferred.isEmpty)
                }
                List {
                    ForEach(controller.corrections) { item in
                        HStack { Text(item.heard); Spacer(); Image(systemName: "arrow.right").foregroundStyle(.secondary); Spacer(); Text(item.preferred) }
                    }
                    .onDelete(perform: controller.removeCorrections)
                }
                .frame(minHeight: 120)
                Text("Corrections stay on this Mac and are applied to future dictation. Add names, products, and technical terms.")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("Copy vocabulary JSON") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(controller.vocabularyJSON(), forType: .string)
                        vocabularyMessage = "Copied. Save or paste this JSON on another device."
                    }
                    Button("Import from clipboard") {
                        importText = NSPasteboard.general.string(forType: .string) ?? ""
                        let count = controller.importVocabulary(importText)
                        vocabularyMessage = count > 0 ? "Imported \(count) correction(s)." : "Clipboard must contain JSON with a corrections or vocabulary list."
                    }
                }
                if !vocabularyMessage.isEmpty { Text(vocabularyMessage).font(.caption).foregroundStyle(.secondary) }
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .frame(width: 560, height: 540)
        .onAppear { controller.requestAccess() }
    }
}
