@testable import Head
import IwmeiUI
import Testing

@Test @MainActor func segmentActions() throws {
    _ = NSApplication.shared
    let nav = UI.segments(["首页", "设置"], selected: 1)
    try #require(nav.segmentCount == 2)
    #expect(nav.trackingMode == .selectOne && nav.selectedSegment == 1)
    #expect(nav.label(forSegment: 0) == "首页" && nav.label(forSegment: 1) == "设置")
    let log = NSTextField(labelWithString: "")
    UI.on(nav, log) { field, sender in
        field.stringValue += "\(sender.selectedSegment)"
    }
    nav.selectedSegment = 0
    #expect(log.stringValue.isEmpty)
    #expect(nav.sendAction(nav.action, to: nav.target))
    #expect(log.stringValue == "0")
    nav.selectedSegment = 1
    nav.isEnabled = false
    _ = nav.sendAction(nav.action, to: nav.target)
    #expect(log.stringValue == "0")
    #expect(UI.segments(["首页"], selected: 2).selectedSegment == 0)
    #expect(UI.segments([]).selectedSegment == -1)
}

@Test @MainActor func compactToolbarAndContent() throws {
    _ = NSApplication.shared
    let field = UI.txtin("名称")
    let content = UI.slot(field)
    let title = String(repeating: "线缆", count: 12)
    let nav = UI.segments(["串流", "矩阵", title, "监控", "设置"], selected: 2)
    let status = NSTextField(labelWithString: "待办 12 · 已完成 3")
    let window = Host.compact(content, title: "工作区", navigation: nav, status: status, solid: true)
    defer { window.close() }
    let root = try #require(window.contentView as? Backdrop)
    let toolbar = try #require(window.toolbar)
    #expect(window.isOpaque && root.effect == nil)
    #expect(window.toolbarStyle == .unifiedCompact && window.titleVisibility == .hidden)
    let pageItem = try #require(toolbar.items.first { $0.view === nav })
    let infoItem = try #require(toolbar.items.first { $0.view === status })
    #expect(toolbar.centeredItemIdentifiers.contains(pageItem.itemIdentifier))
    #expect(pageItem.visibilityPriority == .high && infoItem.visibilityPriority == .low)
    #expect(status.usesSingleLineMode && status.lineBreakMode == .byTruncatingTail)
    #expect(status.allowsExpansionToolTips && nav.toolTip(forSegment: 2) == title)
    #expect(!nav.isDescendant(of: content) && !status.isDescendant(of: content))
    let close = try #require(window.standardWindowButton(.closeButton))
    status.stringValue = String(repeating: "状态", count: 40)
    for size in [CGSize(width: 760, height: 480), CGSize(width: 1080, height: 620)] {
        window.setContentSize(size)
        root.superview?.layoutSubtreeIfNeeded()
        root.layoutSubtreeIfNeeded()
        let pages = nav.convert(nav.bounds, to: nil)
        let info = status.convert(status.bounds, to: nil)
        #expect(nav.window === window && status.window === window)
        #expect(!pages.isEmpty && !info.isEmpty && !pages.intersects(info))
        #expect(root.bounds.contains(pages) && root.bounds.contains(info))
        let region = content.convert(content.bounds, to: nil)
        #expect(root.bounds.size == size)
        #expect(!region.isEmpty && region == window.contentLayoutRect)
        #expect(!region.intersects(pages) && !region.intersects(info))
        #expect(!region.intersects(close.convert(close.bounds, to: nil)))
        #expect(nav.selectedSegment == 2)
    }
    #expect(window.makeFirstResponder(field))
    let editor = try #require(field.currentEditor())
    for reduced in [false, true] {
        root.refresh(reduced)
        root.layoutSubtreeIfNeeded()
        #expect(window.isOpaque == reduced)
        #expect(window.firstResponder === editor && field.currentEditor() === editor)
        #expect(nav.selectedSegment == 2 && window.toolbar === toolbar)
        #expect(content.convert(content.bounds, to: nil) == window.contentLayoutRect)
    }
    #expect(!window.isVisible)
}
