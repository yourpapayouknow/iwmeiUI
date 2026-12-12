// 验证品牌颜色与原生状态
import Testing
@testable import IwmeiUI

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
