import AppKit
import ApplicationServices

@MainActor
final class SelectionReader {
    func readSelectedText() async throws -> String {
        if let text = readViaAccessibility(), !text.isEmpty {
            return text
        }
        return try await readViaClipboardFallback()
    }

    private func readViaAccessibility() -> String? {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        guard AXIsProcessTrustedWithOptions(options) else {
            return nil
        }

        let systemWideElement = AXUIElementCreateSystemWide()
        var focusedObject: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            systemWideElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedObject
        ) == .success,
              let focusedObject else {
            return nil
        }

        var selectedText: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            focusedObject as! AXUIElement,
            kAXSelectedTextAttribute as CFString,
            &selectedText
        )

        guard result == .success else {
            return nil
        }
        return selectedText as? String
    }

    private func readViaClipboardFallback() async throws -> String {
        guard AXIsProcessTrusted() else {
            throw SelectionError.accessibilityPermissionRequired
        }

        let pasteboard = NSPasteboard.general
        let snapshot = PasteboardSnapshot(pasteboard: pasteboard)
        pasteboard.clearContents()

        simulateCopy()
        try await Task.sleep(nanoseconds: 160_000_000)

        let text = pasteboard.string(forType: .string) ?? ""
        snapshot.restore(to: pasteboard)
        return text
    }

    private func simulateCopy() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 8, keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 8, keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}

private struct PasteboardSnapshot {
    private let items: [[NSPasteboard.PasteboardType: Data]]

    init(pasteboard: NSPasteboard) {
        items = pasteboard.pasteboardItems?.map { item in
            var values: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) {
                    values[type] = data
                }
            }
            return values
        } ?? []
    }

    func restore(to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        let restoredItems = items.map { values in
            let item = NSPasteboardItem()
            for (type, data) in values {
                item.setData(data, forType: type)
            }
            return item
        }
        pasteboard.writeObjects(restoredItems)
    }
}

enum SelectionError: LocalizedError {
    case accessibilityPermissionRequired

    var errorDescription: String? {
        switch self {
        case .accessibilityPermissionRequired:
            return "需要在系统设置的“隐私与安全性 -> 辅助功能”中允许本应用，才能读取选中文字。"
        }
    }
}
