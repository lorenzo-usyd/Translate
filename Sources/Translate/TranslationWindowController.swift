import AppKit
import SwiftUI

@MainActor
final class TranslationWindowController {
    private var panel: NSPanel?

    func show(state: TranslationViewState) {
        if panel == nil {
            let panel = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 360),
                styleMask: [.nonactivatingPanel, .titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            panel.title = "Translate"
            panel.isFloatingPanel = true
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.hidesOnDeactivate = false
            panel.center()
            self.panel = panel
        }

        panel?.contentView = NSHostingView(rootView: TranslationResultView(state: state))
        panel?.makeKeyAndOrderFront(nil)
    }
}

enum TranslationViewState {
    case loading(String)
    case result(original: String, translation: String, domain: PromptDomain)
    case error(String)
}

struct TranslationResultView: View {
    let state: TranslationViewState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch state {
            case .loading(let message):
                HStack(spacing: 10) {
                    ProgressView()
                    Text(message)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .result(let original, let translation, let domain):
                HStack {
                    Text(domain.displayName)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary, in: Capsule())
                    Spacer()
                    Button("复制译文") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(translation, forType: .string)
                    }
                }

                Text(original)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)

                Divider()

                ScrollView {
                    Text(translation)
                        .font(.body)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

            case .error(let message):
                VStack(alignment: .leading, spacing: 10) {
                    Text("翻译失败")
                        .font(.headline)
                    Text(message)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .frame(width: 520, height: 360)
    }
}
