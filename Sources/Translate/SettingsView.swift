import AppKit
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: SettingsStore
    @State private var apiKeyDraft: String
    @State private var apiKeyStatus: String = ""

    init(settings: SettingsStore) {
        self.settings = settings
        _apiKeyDraft = State(initialValue: settings.apiKey)
    }

    var body: some View {
        Form {
            Section("MiniMax API") {
                HStack {
                    SecureField("API Key", text: $apiKeyDraft)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(saveAPIKey)

                    Button("粘贴") {
                        apiKeyDraft = NSPasteboard.general.string(forType: .string) ?? apiKeyDraft
                    }

                    Button("保存") {
                        saveAPIKey()
                    }
                    .keyboardShortcut(.defaultAction)
                }

                if !apiKeyStatus.isEmpty {
                    Text(apiKeyStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                TextField("Base URL", text: $settings.baseURL)
                TextField("Model", text: $settings.model)
            }

            Section("Translation") {
                TextField("Target Language", text: $settings.targetLanguage)
                Picker("Default Prompt Mode", selection: $settings.promptDomain) {
                    ForEach(PromptDomain.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
            }

            Section("Shortcut") {
                HStack {
                    Text("Translate selected text")
                    Spacer()
                    Text("Option + D")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Permissions") {
                Text("首次使用时，请在系统设置的“隐私与安全性 -> 辅助功能”中允许本应用。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 520, height: 420)
    }

    private func saveAPIKey() {
        settings.apiKey = apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        apiKeyStatus = settings.hasAPIKey ? "API Key 已保存到 Keychain。" : "API Key 已清空。"
    }
}
