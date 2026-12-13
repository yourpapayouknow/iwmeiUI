import SwiftUI
import IwmeiUISwiftUI

@MainActor @Observable private final class Pages {
    var selected = 0
}

private struct Workspace: View {
    let pages: Pages
    @State private var text = ""
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme: Theme = scheme == .dark ? .dark : .light
        VStack(alignment: .leading, spacing: 12) {
            if pages.selected == 0 {
                Text("输入或粘贴文字，关闭窗口后不保存。")
                    .foregroundStyle(Color(nsColor: theme.muted))
                TextEditor(text: $text)
                    .accessibilityLabel("正文")
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Color(nsColor: theme.inset), in: RoundedRectangle(cornerRadius: Theme.fieldRadius))
            } else {
                Text("共 \(text.count) 个字符").font(.title2.bold())
                Text("不含空白：\(text.lazy.filter { !$0.isWhitespace }.count)")
                Text("行数：\(text.isEmpty ? 0 : text.lazy.filter(\.isNewline).count + 1)")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(20)
        .foregroundStyle(Color(nsColor: theme.text))
        .tint(Color(nsColor: theme.accent))
    }
}

private func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("SwiftUIStarter：\(message)\n".utf8))
    exit(1)
}

@MainActor private func checkLaunch(_ window: NSWindow) {
    DispatchQueue.main.async {
        window.contentView?.layoutSubtreeIfNeeded()
        guard !window.isVisible, !NSApp.isActive, window.toolbar != nil,
              window.contentView?.bounds.isEmpty == false else { fail("离屏启动检查失败。") }
        window.close()
        print("SwiftUIStarter --smoke OK")
        NSApp.terminate(nil)
    }
}

private let args = CommandLine.arguments.dropFirst()
private let smoke = args.elementsEqual(["--smoke"])
guard args.isEmpty || smoke else { fail("用法：SwiftUIStarter [--smoke]") }

let started = Host.run(policy: smoke ? .accessory : .regular, present: smoke ? checkLaunch : nil) {
    let pages = Pages()
    let tabs = UI.segments(["正文", "统计"])
    UI.on(tabs, pages) { model, control in model.selected = control.selectedSegment }
    return Host.compact(title: "字数统计", navigation: tabs) {
        Workspace(pages: pages)
    }
}
if !started { fail("无法启动独立窗口。") }
