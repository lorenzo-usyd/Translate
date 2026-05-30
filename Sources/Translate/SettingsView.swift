import SwiftUI

struct SettingsView: View {
    @Bindable var settings: SettingsStore

    var body: some View {
        Form {
            Section("MiniMax API") {
                SecureField("API Key", text: $settings.apiKey)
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
}
