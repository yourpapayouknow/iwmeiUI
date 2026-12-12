// 检查两种尺寸下的切页、输入保持和主题变更
import Gallery
import IwmeiUI
import Testing

@Test @MainActor func pgflw() throws {
    _ = NSApplication.shared
    let sample = Gallery()
    let window = Scene.wnd(sample)
    defer { window.close() }
    var model = Model()
    sample.apply(model)
    let nav = sample.subviews.compactMap { $0 as? Button }
    let card = try #require(sample.subviews.compactMap { $0 as? Surface }.first)
    let slot = try #require(card.subviews.compactMap { $0 as? Surface }.first { $0.input != nil })
    let input = try #require(slot.input)
    #expect(nav.count == 3)
    #expect(slot.isHidden)
    for size in [CGSize(width: 760, height: 480), CGSize(width: 1080, height: 620)] {
        window.setContentSize(size)
        model.settings = true
        model.text = "中文输入"
        sample.apply(model)
        sample.layoutSubtreeIfNeeded()
        #expect(sample.bounds.contains(card.frame))
        #expect(card.bounds.contains(slot.frame))
        #expect(!slot.isHidden)
        #expect(nav[1].state == .on)
        model.settings = false
        model.light.toggle()
        sample.apply(model)
        #expect(slot.isHidden)
        #expect(input.stringValue == "中文输入")
        #expect(nav[0].state == .on)
    }
}

// 检查基准操作周期
@Test func seq() {
    var state = Model()
    for step in 0..<120 { state.step(step) }
    #expect(!state.settings && !state.light && !state.checked)
    #expect(state.text.isEmpty && !state.warning && state.enabled)
}
