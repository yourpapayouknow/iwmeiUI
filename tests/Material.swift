// 验证材质切换不重建业务内容
@testable import Head
import IwmeiUI
import Testing

// 系统降级、恢复与窗口缩放
@Test @MainActor func mtrl() throws {
    _ = NSApplication.shared
    let field = NSTextField(string: "保留中文")
    let window = Host.wnd(field)
    defer { window.close() }
    let host = try #require(window.contentView as? Backdrop)
    host.refresh(false)
    let effect = try #require(host.effect)
    if #available(macOS 26, *) {
        #expect(NSStringFromClass(type(of: effect)) == "NSGlassEffectView")
    } else {
        #expect(effect is NSVisualEffectView)
    }
    #expect(host.subviews.first === effect)
    #expect(host.subviews.last === field)
    #expect(!window.isOpaque)
    window.setContentSize(CGSize(width: 760, height: 480))
    host.layoutSubtreeIfNeeded()
    #expect(effect.frame == host.bounds)
    host.refresh(true)
    #expect(window.isOpaque && host.effect == nil)
    #expect(effect.superview == nil)
    host.refresh(false)
    host.refresh(false)
    #expect(host.subviews.count == 2)
    #expect(field.superview === host && field.stringValue == "保留中文")
    let fallback = try #require(Backdrop.material(glass: false) as? NSVisualEffectView)
    #expect(fallback.material == .sidebar && fallback.blendingMode == .behindWindow)
    #expect(fallback.state == .active)
}

// 默认入口兼容直接把控件贴到根视图顶边的应用
@Test @MainActor func plainWindowContent() throws {
    _ = NSApplication.shared
    let root = NSView()
    let button = NSButton(title: "提交", target: nil, action: nil)
    button.isBordered = false
    button.translatesAutoresizingMaskIntoConstraints = false
    root.addSubview(button)
    NSLayoutConstraint.activate([
        button.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12),
        button.topAnchor.constraint(equalTo: root.topAnchor),
        button.widthAnchor.constraint(equalToConstant: 96),
        button.heightAnchor.constraint(equalToConstant: 36)
    ])
    let window = Host.wnd(root)
    defer { window.close() }
    let close = try #require(window.standardWindowButton(.closeButton))
    for size in [CGSize(width: 760, height: 480), CGSize(width: 1080, height: 620)] {
        window.setContentSize(size)
        window.contentView?.layoutSubtreeIfNeeded()
        let rect = button.convert(button.bounds, to: nil)
        #expect(root.bounds.size == size && window.contentLayoutRect.size == size)
        #expect(!rect.isEmpty && window.contentLayoutRect.contains(rect))
        #expect(!rect.intersects(close.convert(close.bounds, to: nil)))
    }
}

// 材质铺满窗口，交互控件避开系统标题栏
@Test @MainActor func unifiedChrome() throws {
    _ = NSApplication.shared
    let root = NSView(), card = UI.crd()
    let nav = UI.navsvg("任务", settings: false), theme = UI.bttn("浅色模式")
    let title = NSTextField(labelWithString: "任务清单")
    let input = UI.txtin("新任务"), slot = UI.slot(input)
    UI.column([slot], in: card)
    UI.sidebar(in: root, items: [nav], title: title, trailing: theme, pages: [card])
    let window = Host.wnd(root, title: "任务", unifiedTitlebar: true)
    defer { window.close() }
    let host = try #require(window.contentView as? Backdrop)
    host.refresh(false)
    let effect = try #require(host.effect)
    #expect(window.styleMask.contains([.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]))
    #expect(window.title == "任务" && window.titleVisibility == .visible)
    #expect(window.titlebarAppearsTransparent && window.titlebarSeparatorStyle == .none)
    #expect(window.isMovable && window.contentMinSize == CGSize(width: 760, height: 480))
    for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
        let button = try #require(window.standardWindowButton(kind))
        #expect(button.window === window && !button.isHidden)
    }
    for size in [window.contentMinSize, CGSize(width: 1080, height: 620)] {
        window.setContentSize(size)
        host.layoutSubtreeIfNeeded()
        #expect(root.frame == host.bounds && effect.frame == host.bounds)
        let safe = window.contentLayoutRect
        #expect(safe.height < host.bounds.height)
        for view in [nav, title, theme, card, slot, input] as [NSView] {
            let rect = view.convert(view.bounds, to: nil)
            #expect(!rect.isEmpty && safe.contains(rect))
        }
    }
    #expect(window.makeFirstResponder(input))
    let editor = try #require(input.currentEditor())
    for reduce in [true, false] {
        host.refresh(reduce)
        #expect(window.isOpaque == reduce)
        #expect(window.firstResponder === editor && input.currentEditor() === editor)
    }
    #expect(!window.isVisible)
}
