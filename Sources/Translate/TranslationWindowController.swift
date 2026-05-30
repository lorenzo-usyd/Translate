import AppKit
import SwiftUI

/// 流式翻译会话：译文随 token 到达逐字增长，UI 实时跟随。
@MainActor
final class StreamingTranslation: ObservableObject {
    @Published var translation = ""
    @Published var isStreaming = true

    let original: String
    let domain: PromptDomain

    init(original: String, domain: PromptDomain) {
        self.original = original
        self.domain = domain
    }

    func append(_ chunk: String) {
        translation += chunk
    }

    func finish() {
        isStreaming = false
    }
}

@MainActor
final class TranslationWindowController {
    private var panel: NSPanel?

    private func ensurePanel() -> NSPanel {
        if let panel {
            return panel
        }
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
        return panel
    }

    func show(state: TranslationViewState) {
        let panel = ensurePanel()
        panel.contentView = NSHostingView(rootView: TranslationResultView(state: state))
        panel.makeKeyAndOrderFront(nil)
    }

    /// 打开一个流式会话窗口，返回可持续写入的对象。
    func showStreaming(original: String, domain: PromptDomain) -> StreamingTranslation {
        let stream = StreamingTranslation(original: original, domain: domain)
        let panel = ensurePanel()
        panel.contentView = NSHostingView(rootView: StreamingResultView(stream: stream))
        panel.makeKeyAndOrderFront(nil)
        return stream
    }
}

enum TranslationViewState {
    case loading(String)
    case error(String)
}

/// 流式结果视图：边到边显示，未结束时显示打字机光标。
struct StreamingResultView: View {
    @ObservedObject var stream: StreamingTranslation
    @State private var cursorVisible = true

    private let cursorTimer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(stream.domain.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.quaternary, in: Capsule())
                Spacer()
                Button("复制译文") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(stream.translation, forType: .string)
                }
                .disabled(stream.translation.isEmpty)
            }

            Text(stream.original)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(4)

            Divider()

            ScrollView {
                Group {
                    if stream.translation.isEmpty && stream.isStreaming {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text("正在翻译...").foregroundStyle(.secondary)
                        }
                    } else {
                        // 译文 + 闪烁光标拼成一段，光标紧跟最后一个字符
                        (Text(stream.translation)
                            + Text(stream.isStreaming && cursorVisible ? "▌" : "")
                                .foregroundColor(.accentColor))
                            .font(.body)
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .frame(width: 520, height: 360)
        .onReceive(cursorTimer) { _ in
            cursorVisible.toggle()
        }
    }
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

            case .error(let message):
                VStack(alignment: .leading, spacing: 10) {
                    Text("翻译失败")
                        .font(.headline)
                    Text(message)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    Button("打开辅助功能设置") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .frame(width: 520, height: 360)
    }
}
