import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let settings = SettingsStore()
    private let hotKeyManager = HotKeyManager()
    private let selectionReader = SelectionReader()
    private let windowController = TranslationWindowController()
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureMenu()
        hotKeyManager.register {
            Task { @MainActor in
                await self.translateSelection()
            }
        }
    }

    private func configureMenu() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "译"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Translate Selection", action: #selector(translateSelectionFromMenu), keyEquivalent: "d"))
        menu.addItem(NSMenuItem.separator())

        let modeMenu = NSMenu()
        for mode in PromptDomain.allCases {
            let item = NSMenuItem(title: mode.displayName, action: #selector(changeMode(_:)), keyEquivalent: "")
            item.representedObject = mode.rawValue
            item.state = settings.promptDomain == mode ? .on : .off
            modeMenu.addItem(item)
        }
        let modeItem = NSMenuItem(title: "Prompt Mode", action: nil, keyEquivalent: "")
        menu.setSubmenu(modeMenu, for: modeItem)
        menu.addItem(modeItem)

        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        self.statusItem = statusItem
        statusItem.menu = menu
    }

    @objc private func translateSelectionFromMenu() {
        Task { @MainActor in
            await translateSelection()
        }
    }

    @objc private func changeMode(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let mode = PromptDomain(rawValue: rawValue) else {
            return
        }
        settings.promptDomain = mode
        configureMenu()
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView(settings: settings)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 420),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Translate Settings"
            window.contentView = NSHostingView(rootView: view)
            window.center()
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func translateSelection() async {
        guard settings.hasAPIKey else {
            windowController.show(state: .error("请先在设置里配置 MiniMax API Key。"))
            openSettings()
            return
        }

        do {
            let text = try await selectionReader.readSelectedText()
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                windowController.show(state: .error("没有读取到选中文字。"))
                return
            }

            let provider = MiniMaxTranslationProvider(
                apiKey: settings.apiKey,
                baseURL: settings.baseURL,
                model: settings.model
            )
            let stream = windowController.showStreaming(
                original: text,
                domain: settings.promptDomain
            )
            for try await chunk in provider.translateStream(
                text,
                targetLanguage: settings.targetLanguage,
                domain: settings.promptDomain
            ) {
                stream.append(chunk)
            }
            stream.finish()
        } catch {
            windowController.show(state: .error(error.localizedDescription))
        }
    }
}
