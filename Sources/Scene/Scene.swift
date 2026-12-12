// 共享对照场景的原生窗口
@_exported import Head
@MainActor public enum Scene {
    // 设置标准窗口与可降级材质
    public static func wnd(_ view: NSView) -> NSWindow {
        let rect = CGRect(x: 0, y: 0, width: 1080, height: 620)
        let window = NSWindow(contentRect: rect, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = "iwmeiUI"
        window.contentMinSize = CGSize(width: 760, height: 480)
        let effect = NSVisualEffectView(frame: rect)
        effect.material = .sidebar
        effect.blendingMode = .behindWindow
        effect.state = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? .inactive : .active
        window.contentView = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? NSView(frame: rect) : effect
        view.frame = rect
        view.autoresizingMask = [.width, .height]
        window.contentView?.addSubview(view)
        window.center()
        return window
    }
}
