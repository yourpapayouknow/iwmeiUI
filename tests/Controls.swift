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
