// 验证品牌颜色与原生状态
import Testing
import IwmeiUI

@Test @MainActor func ctrlsts() {
    _ = NSApplication.shared
    for theme in Theme.allCases {
        #expect(theme.text != theme.card)
        #expect(theme.primary != theme.field)
    }
    #expect(abs(Theme.dark.primary.redComponent - 251.0/255) < 0.001)
    #expect(abs(Theme.light.canvas.blueComponent - 229.0/255) < 0.001)
    let field = UI.txtin("")
    #expect(field.stringValue.isEmpty)
    field.stringValue = "输入abc"
    UI.enbl(field, false)
    #expect(!field.isEnabled)
    #expect(field.stringValue == "输入abc")
    for button in [UI.chck("记录"), UI.tggl("启用")] {
        button.performClick(nil)
        #expect(button.state == .on)
        UI.enbl(button, false)
        #expect(!button.isEnabled)
    }
    for settings in [true, false] {
        let nav = UI.navsvg("分类", settings: settings)
        #expect(nav.image != nil)
        #expect(nav.accessibilityLabel() == "分类")
        UI.navsel(nav, true)
        #expect(nav.state == .on)
        UI.navsel(nav, false)
        #expect(nav.state == .off)
    }
    #expect(UI.stts("", warning: true).warning)
}

// 锁定Windows端透明度与阴影层级
@Test func frostclr() {
    for (theme, values) in [(Theme.dark, [0.42, 0.76, 0.92, 0.78]), (.light, [0.38, 0.32, 0.65, 0.60])] {
        let colors = [theme.wash, theme.panel, theme.frost, theme.inset]
        for (color, expected) in zip(colors, values) {
            #expect(abs(Double(color.alphaComponent) - expected) < 0.001)
        }
        #expect(theme.near > theme.far)
    }
}

// 只通过公开入口构造两个独立窗口与编辑菜单
@Test @MainActor func wndiso() {
    _ = NSApplication.shared
    let first = Host.wnd(NSView(), title: "甲", solid: true)
    let second = Host.wnd(NSView(), title: "乙")
    defer { first.close(); second.close() }
    UI.wndstyl(first, .light)
    UI.wndstyl(second, .dark)
    #expect(first.title == "甲" && second.title == "乙")
    #expect(first.appearance?.name == .aqua)
    #expect(second.appearance?.name == .darkAqua)
    #expect(first.isOpaque)
    #expect(Host.menu().items.last?.submenu?.items.map(\.keyEquivalent) == ["z", "x", "c", "v", "a"])
}

// 替换编辑器后仅新对象触发重绘
@Test @MainActor func fldswap() {
    _ = NSApplication.shared
    let old = UI.txtin("原值"), next = UI.txtin("新值")
    let slot = UI.slot(old)
    let root = NSView()
    let window = Host.wnd(root)
    defer { window.close() }
    root.addSubview(slot)
    slot.frame.size = CGSize(width: 200, height: 38)
    slot.input = next
    slot.layoutSubtreeIfNeeded()
    #expect(old.superview == nil && next.superview === slot)
    #expect(next.frame == CGRect(x: 12, y: 9, width: 176, height: 20))
    NotificationCenter.default.post(name: NSControl.textDidBeginEditingNotification, object: old)
    #expect(!slot.editing)
    NotificationCenter.default.post(name: NSControl.textDidBeginEditingNotification, object: next)
    #expect(slot.editing)
    NotificationCenter.default.post(name: NSControl.textDidEndEditingNotification, object: next)
    #expect(!slot.editing)
    slot.input = nil
    #expect(next.superview == nil)
}

// 检查未知选项不隐藏当前页面
@Test @MainActor func pgsel() {
    _ = NSApplication.shared
    let a = UI.navbtn("甲", nil), b = UI.navbtn("乙", nil)
    let first = NSView(), second = NSView()
    let pages = [(a, [first]), (b, [second])]
    UI.pages(pages, selected: b)
    UI.pages(pages, selected: UI.navbtn("未知", nil))
    #expect(first.isHidden && !second.isHidden)
    #expect(a.state == .off && b.state == .on)
}
