import IwmeiUISwiftUI
import SwiftUI
import Testing

@MainActor @Observable private final class Draft {
    var text = "项目"
}

private struct Editor: View {
    @Bindable var draft: Draft

    var body: some View {
        TextField("名称", text: $draft.text).padding()
    }
}

@MainActor private func input(in view: NSView) -> NSTextField? {
    if let field = view as? NSTextField, field.isEditable { return field }
    for child in view.subviews {
        if let field = input(in: child) { return field }
    }
    return nil
}

@MainActor private func settle(_ root: NSView, until ready: () -> Bool) {
    let end = Date().addingTimeInterval(1)
    repeat {
        root.layoutSubtreeIfNeeded()
        if ready() { return }
        RunLoop.main.run(until: Date().addingTimeInterval(0.01))
    } while Date() < end
}

@Test @MainActor func hostedWindow() throws {
    _ = NSApplication.shared
    let draft = Draft()
    let window = Host.wnd(title: "编辑", solid: true) { Editor(draft: draft) }
    defer { window.close() }
    let root = try #require(window.contentView)
    settle(root) { input(in: root)?.stringValue == draft.text }
    let field = try #require(input(in: root))
    #expect(window.toolbar == nil && window.isOpaque && !window.isVisible)
    #expect(field.stringValue == "项目")
    #expect(window.contentLayoutRect.contains(field.convert(field.bounds, to: nil)))
}

@Test @MainActor func nativeNavigationAndSwiftUIBinding() throws {
    _ = NSApplication.shared
    let draft = Draft()
    let nav = UI.segments(["项目", "偏好"])
    UI.on(nav, draft) { value, sender in
        value.text = sender.label(forSegment: sender.selectedSegment) ?? ""
    }
    let window = Host.compact(title: "设置", navigation: nav) { Editor(draft: draft) }
    defer { window.close() }
    let root = try #require(window.contentView)
    settle(root) { input(in: root)?.stringValue == "项目" }
    let field = try #require(input(in: root))
    #expect(window.toolbar?.items.contains { $0.view === nav } == true)
    #expect(field.stringValue == draft.text)
    nav.selectedSegment = 1
    #expect(draft.text == "项目")
    #expect(nav.sendAction(nav.action, to: nav.target))
    settle(root) { field.stringValue == "偏好" }
    #expect(draft.text == "偏好" && field.stringValue == draft.text)
    #expect(window.makeFirstResponder(field))
    let editor = try #require(field.currentEditor() as? NSTextView)
    editor.insertText("校对", replacementRange: NSRange(location: 0, length: 2))
    settle(root) { draft.text == "校对" }
    #expect(draft.text == "校对")
    window.setContentSize(window.contentMinSize)
    root.layoutSubtreeIfNeeded()
    #expect(input(in: root) === field && field.currentEditor() === editor)
    #expect(window.contentLayoutRect.contains(field.convert(field.bounds, to: nil)))
    #expect(!window.isVisible)
}
