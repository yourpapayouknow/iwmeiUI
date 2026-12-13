import IwmeiUI
import Testing
@testable import StandaloneSettings

@MainActor private func find<T: NSView>(_ root: NSView, _ id: String, _ type: T.Type) -> T? {
    if root.identifier?.rawValue == id { return root as? T }
    for child in root.subviews {
        if let view = find(child, id, type) { return view }
    }
    return nil
}

@Suite(.serialized) @MainActor struct StandaloneSettingsTests {
    @Test func editMenu() throws {
        _ = NSApplication.shared
        let window = Host.wnd(SettingsContent(), title: "项目设置")
        defer { window.close() }
        let menu = Host.menu()
        let items = menu.items.flatMap { $0.submenu?.items ?? [] }
        for (key, action) in [("q", "terminate:"), ("z", "undo:"), ("x", "cut:"),
                              ("c", "copy:"), ("v", "paste:"), ("a", "selectAll:")] {
            #expect(items.contains { $0.keyEquivalent == key && $0.action == NSSelectorFromString(action) })
        }
        let select = try #require(items.first { $0.keyEquivalent == "a" })
        let action = try #require(select.action)
        let root = try #require(window.contentView)
        root.layoutSubtreeIfNeeded()
        let field = try #require(find(root, "name", NSTextField.self))
        field.stringValue = "剪辑 🎧"
        #expect(window.makeFirstResponder(field))
        let editor = try #require(field.currentEditor())
        #expect(window.firstResponder === editor)
        editor.selectedRange = NSRange(location: 0, length: 0)
        #expect(editor.tryToPerform(action, with: select))
        #expect(editor.selectedRange == NSRange(location: 0, length: field.stringValue.utf16.count))
        #expect(!window.isVisible)
    }

    @Test func projectFlow() throws {
        _ = NSApplication.shared
        let window = Host.wnd(SettingsContent(), title: "项目设置")
        defer { window.close() }
        let root = try #require(window.contentView)
        let project = try #require(find(root, "projectNav", Button.self))
        let preferences = try #require(find(root, "preferencesNav", Button.self))
        let editor = try #require(find(root, "name", NSTextField.self))
        let apply = try #require(find(root, "apply", Button.self))
        let status = try #require(find(root, "status", Surface.self))
        let trim = try #require(find(root, "trim", Button.self))
        let theme = try #require(find(root, "theme", Button.self))
        #expect(project.image?.isValid == true && preferences.image?.isValid == true)
        #expect(window.appearance?.name == .darkAqua)
        #expect(project.state == .on && preferences.state == .off)
        #expect(!editor.isHiddenOrHasHiddenAncestor && trim.isHiddenOrHasHiddenAncestor)
        let original = window.title
        editor.stringValue = "  "
        apply.performClick(nil)
        #expect(window.title == original && status.warning)
        editor.stringValue = "  项目 A  "
        #expect(window.title == original)
        #expect(editor.sendAction(editor.action, to: editor.target))
        #expect(window.title == "项目 A" && !status.warning)
        #expect(status.message == "已应用项目名称")
        #expect(window.contentMinSize == CGSize(width: 760, height: 480))
        var previousWidth: CGFloat = 0
        for size in [window.contentMinSize, CGSize(width: 1080, height: 620)] {
            window.setContentSize(size)
            root.layoutSubtreeIfNeeded()
            for view in [project, preferences, editor, apply, status] as [NSView] {
                #expect(!view.bounds.isEmpty && root.bounds.contains(view.convert(view.bounds, to: root)))
            }
            #expect(editor.bounds.width > previousWidth)
            #expect(editor.superview?.bounds.height == 38)
            #expect(apply.bounds.height == 36 && apply.bounds.width >= 96)
            #expect(status.bounds.height == 36)
            previousWidth = editor.bounds.width
            #expect(editor.convert(editor.bounds, to: root).maxX < apply.convert(apply.bounds, to: root).minX)
        }
        preferences.performClick(nil)
        root.layoutSubtreeIfNeeded()
        #expect(project.state == .off && preferences.state == .on)
        #expect(editor.isHiddenOrHasHiddenAncestor && !trim.isHiddenOrHasHiddenAncestor)
        #expect(trim.state == .on)
        trim.performClick(nil)
        theme.performClick(nil)
        #expect(window.appearance?.name == .aqua)
        project.performClick(nil)
        #expect(editor.stringValue == "  项目 A  ")
        #expect(window.title == "项目 A")
        apply.performClick(nil)
        #expect(window.title == "  项目 A  ")
        preferences.performClick(nil)
        #expect(trim.state == .off)
        theme.performClick(nil)
        #expect(window.appearance?.name == .darkAqua)
    }
}
