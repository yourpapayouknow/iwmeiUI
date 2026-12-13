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

// 浅色组件只取设计色卡中的颜色
@Test func lightPalette() {
    let t = Theme.light
    let palette: [(Int, [NSColor])] = [
        (0xF1EBE5, [t.canvas, t.pane, t.field, t.wash, t.panel, t.inset]),
        (0xFBF8F5, [t.card, t.rim, t.frost, t.secondary, t.lip]),
        (0x102F40, [t.text, t.primaryInk, t.shade]), (0x4A6B79, [t.muted]),
        (0xD8CDC4, [t.line, t.outline]), (0xFF925B, [t.primary]),
        (0xA94F27, [t.accent, t.edge, t.focus]),
        (0xFFE2D2, [t.hover, t.tint, t.selection, t.notice])
    ]
    for (expected, colors) in palette {
        for color in colors {
            let components = [color.redComponent, color.greenComponent, color.blueComponent]
            let rgb = components.reduce(0) { ($0 << 8) | Int(($1 * 255).rounded()) }
            #expect(rgb == expected)
        }
    }
}

// 分区不叠涂，半透明卡片和输入槽各保留自己的层次
@Test func frostclr() {
    for (theme, values) in [
        (Theme.dark, [0.36, 0.44, 0.50, 0.48, 0.20, 0.60, 0.82, 0.68, 0.38]),
        (.light, [0.28, 0.32, 0.44, 0.38, 0.80, 0.54, 0.76, 0.60, 0.42])
    ] {
        let colors = [theme.wash, theme.panel, theme.frost, theme.inset, theme.selection,
                      theme.secondary, theme.notice, theme.outline, theme.lip]
        for (color, expected) in zip(colors, values) {
            #expect(abs(Double(color.alphaComponent) - expected) < 0.001)
        }
        #expect(theme.near > theme.far)
    }
}

@Test @MainActor func surfaceShape() throws {
    _ = NSApplication.shared
    #expect(Theme.fieldRadius == 8 && Theme.cardRadius == 12 && Theme.pillRadius == 18)
    let card = UI.crd()
    card.frame.size = CGSize(width: 240, height: 84)
    card.layoutSubtreeIfNeeded()
    let face = try #require(card.layer?.sublayers?.first { $0.borderWidth > 0 })
    #expect(face.cornerRadius == Theme.cardRadius)
    let shadow = try #require(face.shadowPath)
    #expect(!shadow.contains(CGPoint(x: face.bounds.midX, y: face.bounds.midY)))
    #expect(shadow.contains(CGPoint(x: 1, y: face.bounds.midY)))
    let pill = UI.bttn("提交", primary: true)
    pill.frame.size = pill.intrinsicContentSize
    #expect(pill.focusRingMaskBounds == pill.bounds && pill.bounds.height == 2 * Theme.pillRadius)
    let check = UI.chck("")
    check.frame.size = check.intrinsicContentSize
    #expect(check.bounds.size == CGSize(width: 22, height: 36))
    #expect(check.bounds.contains(check.focusRingMaskBounds))
    #expect(check.focusRingMaskBounds.size == CGSize(width: 20, height: 20))
    #expect(check.cell?.accessibilityRole() == .checkBox)
    check.performClick(nil)
    #expect((check.cell?.accessibilityValue() as? NSNumber)?.intValue == 1)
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
