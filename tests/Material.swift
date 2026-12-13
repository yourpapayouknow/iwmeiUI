// 验证材质切换不重建业务内容
@testable import Head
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
}
