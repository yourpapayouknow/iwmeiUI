@_exported import IwmeiUI
import SwiftUI

public extension Head.Host {
    /// 用原生窗口承载 SwiftUI 内容：`Host.wnd(title: "示例") { ContentView() }`。
    static func wnd<Content: View>(
        title: String = "iwmeiUI", solid: Bool = false, unifiedTitlebar: Bool = false,
        @ViewBuilder content: () -> Content
    ) -> NSWindow {
        wnd(hosting(content()), title: title, solid: solid, unifiedTitlebar: unifiedTitlebar)
    }

    /// 分段控件与状态栏仍由 AppKit 管理。用 `UI.on` 将选择写入视图观察的模型。
    static func compact<Content: View>(
        title: String, navigation: NSSegmentedControl, status: NSTextField? = nil, solid: Bool = false,
        @ViewBuilder content: () -> Content
    ) -> NSWindow {
        compact(hosting(content()), title: title, navigation: navigation, status: status, solid: solid)
    }

    private static func hosting<Content: View>(_ content: Content) -> NSHostingView<Content> {
        let view = NSHostingView(rootView: content)
        view.sizingOptions = []
        return view
    }
}
