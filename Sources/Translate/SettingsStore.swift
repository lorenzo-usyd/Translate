import Foundation
import Observation

@Observable
final class SettingsStore {
    private let defaults = UserDefaults.standard
    private let keychainService = "Translate.MiniMax"
    private let apiKeyAccount = "apiKey"

    var apiKey: String {
        get {
            KeychainStore.read(service: keychainService, account: apiKeyAccount)
        }
        set {
            KeychainStore.write(newValue, service: keychainService, account: apiKeyAccount)
        }
    }

    var baseURL: String {
        get {
            defaults.string(forKey: "baseURL") ?? "https://api.minimaxi.com/v1/chat/completions"
        }
        set {
            defaults.set(newValue, forKey: "baseURL")
        }
    }

    var model: String {
        get {
            defaults.string(forKey: "model") ?? "MiniMax-M2.7"
        }
        set {
            defaults.set(newValue, forKey: "model")
        }
    }

    var targetLanguage: String {
        get {
            defaults.string(forKey: "targetLanguage") ?? "简体中文"
        }
        set {
            defaults.set(newValue, forKey: "targetLanguage")
        }
    }

    var promptDomain: PromptDomain {
        get {
            guard let rawValue = defaults.string(forKey: "promptDomain"),
                  let domain = PromptDomain(rawValue: rawValue) else {
                return .general
            }
            return domain
        }
        set {
            defaults.set(newValue.rawValue, forKey: "promptDomain")
        }
    }

    var hasAPIKey: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
