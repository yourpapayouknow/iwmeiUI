// 共享原生窗口和响应链菜单
@MainActor public enum Host {
    // 设置标准窗口与可降级材质
    public static func wnd(_ view: NSView, title: String = "iwmeiUI", solid: Bool = false) -> NSWindow {
        wnd(view, title: title, solid: solid, unifiedTitlebar: false)
    }

    /// 融合标题栏时背景铺满窗口，交互内容须避开系统安全区边缘。
    public static func wnd(_ view: NSView, title: String = "iwmeiUI", solid: Bool = false,
                           unifiedTitlebar: Bool) -> NSWindow {
        let rect = CGRect(x: 0, y: 0, width: 1080, height: 620)
        var style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable]
        if unifiedTitlebar { style.insert(.fullSizeContentView) }
        let window = NSWindow(contentRect: rect, styleMask: style, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = title
        if unifiedTitlebar {
            window.titlebarAppearsTransparent = true
            window.titlebarSeparatorStyle = .none
        }
        window.contentMinSize = CGSize(width: 760, height: 480)
        let surface = Backdrop(frame: rect)
        window.contentView = surface
        if solid { surface.refresh(true) } else { surface.follow() }
        view.frame = surface.bounds
        view.autoresizingMask = [.width, .height]
        surface.addSubview(view)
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


// 背景独立于内容树，切换辅助功能时保留编辑器与第一响应者
final class Backdrop: NSView {
    private(set) var effect: NSView?

    // 订阅系统透明度变化
    func follow() {
        let workspace = NSWorkspace.shared
        workspace.notificationCenter.addObserver(self, selector: #selector(sync(_:)),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        refresh(workspace.accessibilityDisplayShouldReduceTransparency)
    }

    // 读取当前系统设置
    @objc private func sync(_ note: Notification) {
        refresh(NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency)
    }

    // 在同一个内容视图下替换材质
    func refresh(_ reduce: Bool) {
        if reduce {
            effect?.removeFromSuperview()
            effect = nil
        } else if effect == nil {
            let layerView = Self.material()
            layerView.frame = bounds
            layerView.autoresizingMask = [.width, .height]
            addSubview(layerView, positioned: .below, relativeTo: nil)
            effect = layerView
        }
        if let window {
            let theme: Theme = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light
            theme.bckdrp(window)
        }
    }

    // 用旧SDK构建时通过公开的AppKit类名加载原生玻璃
    static func material(glass: Bool = true) -> NSView {
        if #available(macOS 26, *), glass,
           let type = NSClassFromString("NSGlassEffectView") as? NSView.Type {
            let view = type.init()
            if view.responds(to: NSSelectorFromString("setCornerRadius:")) {
                view.setValue(0, forKey: "cornerRadius")
                return view
            }
        }
        let effect = NSVisualEffectView()
        effect.material = .sidebar
        effect.blendingMode = .behindWindow
        effect.state = .active
        return effect
    }
}
