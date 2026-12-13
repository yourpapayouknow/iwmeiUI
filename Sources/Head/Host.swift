// 共享原生窗口和响应链菜单
@MainActor public enum Host {
    // 设置标准窗口与可降级材质
    public static func wnd(_ view: NSView, title: String = "iwmeiUI", solid: Bool = false) -> NSWindow {
        let rect = CGRect(x: 0, y: 0, width: 1080, height: 620)
        let window = NSWindow(contentRect: rect, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = title
        window.contentMinSize = CGSize(width: 760, height: 480)
        if solid || NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency {
            window.contentView = NSView(frame: rect)
        } else {
            let effect = NSVisualEffectView(frame: rect)
            effect.material = .sidebar
            effect.blendingMode = .behindWindow
            effect.state = .active
            window.contentView = effect
        }
        view.frame = rect
        view.autoresizingMask = [.width, .height]
        window.contentView?.addSubview(view)
        window.center()
        return window
    }

    // 构造应用与编辑菜单
    public static func menu() -> NSMenu {
        let bar = NSMenu()
        for (name, items) in [("应用", [("退出", "terminate:", "q")]),
                              ("编辑", [("撤销", "undo:", "z"), ("剪切", "cut:", "x"), ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a")])] {
            let sub = NSMenu(title: name)
            bar.addItem(withTitle: name, action: nil, keyEquivalent: "").submenu = sub
            for (title, action, key) in items {
                sub.addItem(withTitle: title, action: NSSelectorFromString(action), keyEquivalent: key)
            }
        }
        return bar
    }
}
