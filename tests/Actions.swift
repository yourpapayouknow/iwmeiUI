import IwmeiUI
import Testing

@MainActor private final class ActionOwner: NSObject, NSTextFieldDelegate {
    var count = 0
    var selected = false
}

@Test @MainActor func controlActions() {
    _ = NSApplication.shared
    let toggle = UI.tggl("启用")
    let first = ActionOwner()
    UI.on(toggle, first) { owner, sender in
        owner.count += 1
        owner.selected = sender.state == .on
    }
    toggle.state = .off
    #expect(first.count == 0)
    toggle.performClick(nil)
    #expect(first.count == 1 && first.selected)
    UI.enbl(toggle, false)
    _ = toggle.sendAction(toggle.action, to: toggle.target)
    #expect(first.count == 1)
    UI.enbl(toggle, true)

    weak var released: ActionOwner?
    do {
        let second = ActionOwner()
        released = second
        UI.on(toggle, second) { owner, _ in owner.count += 1 }
        toggle.performClick(nil)
        #expect(first.count == 1 && second.count == 1)
    }
    #expect(released == nil)
    toggle.performClick(nil)
    #expect(first.count == 1)
}

@Test @MainActor func textActions() throws {
    _ = NSApplication.shared
    let owner = ActionOwner()
    let field = UI.txtin("项目名称")
    field.delegate = owner
    UI.on(field, owner) { owner, _ in owner.count += 1 }
    #expect(field.delegate === owner)
    #expect(field.cell?.sendsActionOnEndEditing == false)
    let window = Host.wnd(UI.slot(field))
    defer { window.close() }
    window.contentView?.layoutSubtreeIfNeeded()
    #expect(UI.sync(field, text: "项目"))
    #expect(owner.count == 0)
    #expect(window.makeFirstResponder(field))
    let editor = try #require(field.currentEditor() as? NSTextView)
    editor.setMarkedText("拼", selectedRange: NSRange(location: 1, length: 0),
                         replacementRange: NSRange(location: 0, length: 2))
    #expect(editor.hasMarkedText())
    #expect(!UI.sync(field, text: "外部更新"))
    #expect(editor.string == "拼" && editor.hasMarkedText())
    _ = field.sendAction(field.action, to: field.target)
    #expect(owner.count == 0)
    editor.unmarkText()
    #expect(field.sendAction(field.action, to: field.target))
    #expect(owner.count == 1)
    #expect(window.makeFirstResponder(nil))
    #expect(UI.sync(field, text: "已完成"))
    #expect(field.stringValue == "已完成" && owner.count == 1)
    #expect(!window.isVisible)
}
