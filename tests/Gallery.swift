// 检查两种尺寸下的切页、输入保持和主题变更
import Gallery
import IwmeiUI
import Testing

@MainActor private func visible<T: NSView>(_ root: NSView, _ type: T.Type) -> [T] {
    root.subviews.filter { !$0.isHidden }.flatMap { view -> [T] in
        if let match = view as? T { return [match] + visible(view, type) }
        return visible(view, type)
    }
}

@Test @MainActor func pgflw() throws {
    _ = NSApplication.shared
    let sample = Gallery()
    #expect(sample.isFlipped)
    let window = Scene.wnd(sample)
    defer { window.close() }
    var model = Model()
    sample.apply(model)
    let buttons = visible(sample, Button.self)
    let home = try #require(buttons.first { $0.title == "常规" })
    let edit = try #require(buttons.first { $0.title == "输入" })
    let theme = try #require(buttons.first { $0.title == "浅色模式" })
    let card = try #require(visible(sample, Surface.self).first)
    #expect(home.state == .on && edit.state == .off)
    #expect(home.cell?.accessibilityLabel() == "常规")
    #expect(edit.cell?.accessibilityLabel() == "输入")
    #expect(visible(card, Surface.self).allSatisfy { $0.input == nil })
    UI.enbl(edit, false)
    edit.performClick(nil)
    #expect(!edit.isAccessibilityEnabled() && home.state == .on && edit.state == .off)
    UI.enbl(edit, true)
    var previous: NSTextField?
    for size in [CGSize(width: 760, height: 480), CGSize(width: 1080, height: 620)] {
        window.setContentSize(size)
        edit.performClick(nil)
        #expect(edit.state == .on && home.state == .off)
        model.settings = true
        model.text = "中文输入"
        sample.apply(model)
        window.contentView?.layoutSubtreeIfNeeded()
        let slot = try #require(visible(card, Surface.self).first { $0.input != nil })
        let input = try #require(slot.input)
        if let previous { #expect(input === previous) }
        previous = input
        #expect(!card.bounds.isEmpty && sample.bounds.contains(card.convert(card.bounds, to: sample)))
        #expect(!slot.bounds.isEmpty && card.bounds.contains(slot.convert(slot.bounds, to: card)))
        #expect(slot.bounds.size == CGSize(width: card.bounds.width - 40, height: 38))
        #expect(!input.bounds.isEmpty && !input.isHiddenOrHasHiddenAncestor)
        #expect(home.bounds.height == 36 && edit.bounds.height == 36)
        #expect(edit.focusRingMaskBounds == edit.bounds && edit.isAccessibilitySelected())
        #expect(edit.cell?.isAccessibilitySelected() == true)
        #expect(home.cell?.isAccessibilitySelected() == false)
        #expect(input.cell?.accessibilityLabel() == "项目名称")
        #expect(window.makeFirstResponder(input))
        let editor = try #require(input.currentEditor())
        #expect(window.firstResponder === editor)
        model.settings = false
        model.light.toggle()
        sample.apply(model)
        window.contentView?.layoutSubtreeIfNeeded()
        #expect(slot.isHiddenOrHasHiddenAncestor || slot.window == nil)
        #expect(input.currentEditor() == nil)
        #expect(input.stringValue == "中文输入")
        #expect(card.bounds.height == 216)
        #expect(home.state == .on && edit.state == .off)
        #expect(home.cell?.isAccessibilitySelected() == true)
        #expect(edit.cell?.isAccessibilitySelected() == false)
        #expect(window.appearance?.name == (model.light ? .aqua : .darkAqua))
        #expect(theme.title == (model.light ? "深色模式" : "浅色模式"))
        let actions = visible(card, Button.self)
        #expect(Set(actions.map(\.title)) == ["应用", "重置", "自动同步", "保留历史"])
        for action in actions {
            #expect(!action.bounds.isEmpty && card.bounds.contains(action.convert(action.bounds, to: card)))
        }
        let status = try #require(visible(card, Surface.self).first { $0.message != nil })
        #expect(status.bounds.height == 36 && card.bounds.contains(status.convert(status.bounds, to: card)))
        #expect(status.accessibilityRole() == .staticText)
        #expect(status.accessibilityValue() as? String == "已就绪")
    }
}

// 检查基准操作周期
@Test func seq() {
    var state = Model()
    for step in 0..<120 { state.step(step) }
    #expect(!state.settings && !state.light && !state.checked)
    #expect(state.text.isEmpty && !state.warning && state.enabled)
}
