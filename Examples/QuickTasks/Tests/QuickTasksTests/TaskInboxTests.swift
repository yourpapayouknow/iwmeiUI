import IwmeiUI
import Testing
@testable import QuickTasks

@MainActor private extension NSView {
    func control<T: NSView>(_ id: String?, _ type: T.Type) throws -> T {
        func find(_ view: NSView) -> T? {
            if id == nil || view.identifier?.rawValue == id, let found = view as? T { return found }
            for child in (view as? NSStackView)?.arrangedSubviews ?? view.subviews {
                if let found = find(child) { return found }
            }
            return nil
        }
        var found = find(self)
        if found == nil, id != nil {
            for item in window?.toolbar?.items ?? [] {
                if let root = item.view, let match = find(root) { found = match; break }
            }
        }
        return try #require(found, "缺少控件：\(id ?? String(describing: type))")
    }
}

@Suite(.serialized) @MainActor struct TaskInboxTests {
    private func select(_ filter: NSSegmentedControl, _ segment: Int) {
        filter.selectedSegment = segment
        #expect(filter.sendAction(filter.action, to: filter.target))
    }

    @Test func submitAndFilter() throws {
        try withTaskFile { url in
            _ = NSApplication.shared
            let store = try TaskStore(fileURL: url)
            let inbox = TaskInboxView(store: store)
            let window = inbox.makeWindow()
            defer { window.close() }
            window.setContentSize(window.contentMinSize)
            window.contentView?.layoutSubtreeIfNeeded()
            let input = try inbox.control("taskInput", NSTextField.self)
            let add = try inbox.control("addTask", NSButton.self)
            let filter = try inbox.control("taskFilter", NSSegmentedControl.self)
            let toggle = try inbox.control("toggleTask", NSButton.self)
            let delete = try inbox.control("deleteTask", NSButton.self)
            let table = try inbox.control("taskTable", NSTableView.self)
            let empty = try inbox.control("emptyState", NSTextField.self)
            let count = try inbox.control("taskCount", NSTextField.self)
            try #require(filter.segmentCount == 2)
            #expect(filter.selectedSegment == 0)
            #expect(filter.accessibilityLabel() == "任务筛选")
            #expect(filter.label(forSegment: 0) == "待办" && filter.label(forSegment: 1) == "已完成")
            #expect(table.numberOfRows == 0 && !empty.isHiddenOrHasHiddenAncestor)
            #expect(!toggle.isEnabled && !delete.isEnabled)
            #expect(input.accessibilityLabel() == "新任务")
            #expect(table.accessibilityLabel() == "待办任务")
            #expect(window.initialFirstResponder === input)
            #expect(window.makeFirstResponder(input))
            let editor = try #require(input.currentEditor() as? NSTextView)
            editor.insertText("  初剪 🎧  ", replacementRange: NSRange(location: 0, length: 0))
            editor.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            #expect(store.items.map(\.title) == ["初剪 🎧"])
            #expect(input.stringValue.isEmpty && table.selectedRow == 0)
            #expect(input.currentEditor() != nil && window.firstResponder === input.currentEditor())
            #expect(count.stringValue == "待办 1 · 已完成 0")
            #expect(empty.isHiddenOrHasHiddenAncestor && toggle.isEnabled && delete.isEnabled)
            toggle.performClick(nil)
            #expect(table.numberOfRows == 0 && store.items.first?.isDone == true)
            #expect(count.stringValue == "待办 0 · 已完成 1")
            select(filter, 1)
            #expect(filter.selectedSegment == 1 && table.numberOfRows == 1)
            #expect(table.accessibilityLabel() == "已完成的任务")
            input.stringValue = "混音"
            add.performClick(nil)
            #expect(filter.selectedSegment == 0 && table.accessibilityLabel() == "待办任务")
            #expect(count.stringValue == "待办 1 · 已完成 1")
            #expect(table.numberOfRows == 1 && table.selectedRow == 0)
            toggle.performClick(nil)
            #expect(store.items.filter(\.isDone).count == 2)
            #expect(try TaskStore(fileURL: url).items == store.items)
            #expect(!window.isVisible)
        }
    }

    @Test func checkRowAndLayout() throws {
        try withTaskFile { url in
            _ = NSApplication.shared
            let store = try TaskStore(fileURL: url)
            let first = try store.add(String(repeating: "校对录音", count: 20))
            let second = try store.add("导出")
            let inbox = TaskInboxView(store: store)
            let window = inbox.makeWindow()
            defer { window.close() }
            let table = try inbox.control("taskTable", NSTableView.self)
            let input = try inbox.control("taskInput", NSTextField.self)
            let add = try inbox.control("addTask", NSButton.self)
            let scroll = try #require(table.enclosingScrollView)
            let filter = try inbox.control("taskFilter", NSSegmentedControl.self)
            let count = try inbox.control("taskCount", NSTextField.self)
            let theme = try inbox.control("theme", NSButton.self)
            let toolbar = try #require(window.toolbar)
            #expect(toolbar.items.contains { $0.view === filter })
            #expect(toolbar.items.contains { $0.view === count })
            var width: CGFloat = 0
            for size in [CGSize(width: 760, height: 480), CGSize(width: 1080, height: 620)] {
                window.setContentSize(size)
                window.contentView?.superview?.layoutSubtreeIfNeeded()
                window.contentView?.layoutSubtreeIfNeeded()
                let pages = filter.convert(filter.bounds, to: nil)
                let info = count.convert(count.bounds, to: nil)
                #expect(!pages.isEmpty && !info.isEmpty && !pages.intersects(info))
                for view in [input, add, theme, scroll] as [NSView] {
                    let frame = view.convert(view.bounds, to: nil)
                    #expect(!frame.isEmpty && window.contentLayoutRect.contains(frame))
                }
                #expect(!add.convert(add.bounds, to: inbox).intersects(theme.convert(theme.bounds, to: inbox)))
                #expect(input.bounds.width > width)
                width = input.bounds.width
                #expect(input.convert(input.bounds, to: inbox).maxX < add.convert(add.bounds, to: inbox).minX)
                #expect(scroll.bounds.height >= 2 * table.rowHeight)
                #expect(inbox.bounds.contains(scroll.convert(scroll.bounds, to: inbox)))
            }
            table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            let cell = try #require(table.view(atColumn: 0, row: 1, makeIfNecessary: true))
            let check = try cell.control(nil, NSButton.self)
            #expect(check.accessibilityLabel() == second.title)
            check.performClick(nil)
            #expect(store.items.filter(\.isDone).map(\.id) == [second.id])
            #expect(store.items.first == first && table.numberOfRows == 1)
            theme.performClick(nil)
            #expect(window.appearance?.name == .aqua && table.numberOfRows == 1)
        }
    }

    @Test func themePreservesSelectionAndDraft() throws {
        try withTaskFile { url in
            _ = NSApplication.shared
            let store = try TaskStore(fileURL: url)
            try store.add("校对片头")
            try store.add("检查淡出")
            let inbox = TaskInboxView(store: store)
            let window = inbox.makeWindow()
            defer { window.close() }
            inbox.layoutSubtreeIfNeeded()
            let table = try inbox.control("taskTable", NSTableView.self)
            let input = try inbox.control("taskInput", NSTextField.self)
            let count = try inbox.control("taskCount", NSTextField.self)
            let theme = try inbox.control("theme", NSButton.self)
            input.stringValue = "尚未添加"
            table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
            for palette in [Theme.dark, .light, .dark] {
                if window.appearance?.name != (palette == .dark ? .darkAqua : .aqua) { theme.performClick(nil) }
                inbox.layoutSubtreeIfNeeded()
                #expect(table.selectedRow == 1 && input.stringValue == "尚未添加")
                #expect(theme.image != nil && theme.accessibilityLabel() == theme.title)
                #expect(table.enclosingScrollView?.drawsBackground == false)
                #expect(table.backgroundColor.alphaComponent == 0)
                #expect(input.textColor == palette.text && count.textColor == palette.muted)
                let cell = try #require(table.view(atColumn: 0, row: 0, makeIfNecessary: true) as? NSTableCellView)
                #expect(cell.textField?.textColor == palette.text)
            }
        }
    }

    @Test func lastRowStaysVisibleDuringConfirmation() throws {
        try withTaskFile { url in
            _ = NSApplication.shared
            let tasks = (1...12).map { TaskItem(id: UUID(), title: "任务 \($0)", isDone: false) }
            try JSONEncoder().encode(tasks).write(to: url)
            let store = try TaskStore(fileURL: url)
            let inbox = TaskInboxView(store: store)
            let window = inbox.makeWindow()
            defer { window.close() }
            window.setContentSize(window.contentMinSize)
            window.contentView?.layoutSubtreeIfNeeded()
            let table = try inbox.control("taskTable", NSTableView.self)
            let scroll = try #require(table.enclosingScrollView)
            let last = tasks.count - 1
            table.selectRowIndexes(IndexSet(integer: last), byExtendingSelection: false)
            table.scrollRowToVisible(last)
            let height = scroll.documentVisibleRect.height
            try inbox.control("deleteTask", NSButton.self).performClick(nil)
            inbox.layoutSubtreeIfNeeded()
            let visible = scroll.documentVisibleRect
            let row = table.rect(ofRow: last)
            let warning = try inbox.control("taskStatus", Surface.self)
            let cancel = try inbox.control("cancelDelete", NSButton.self)
            for view in [warning, cancel] as [NSView] {
                #expect(!view.isHiddenOrHasHiddenAncestor && !view.bounds.isEmpty)
                #expect(window.contentLayoutRect.contains(view.convert(view.bounds, to: nil)))
            }
            let notice = warning.convert(warning.bounds, to: inbox)
            #expect(!notice.intersects(scroll.convert(scroll.bounds, to: inbox)))
            #expect(visible.height < height)
            #expect(row.minY >= visible.minY && row.maxY <= visible.maxY)
            #expect(table.selectedRow == last && store.items == tasks)
            cancel.performClick(nil)
            inbox.layoutSubtreeIfNeeded()
            #expect(warning.isHiddenOrHasHiddenAncestor && cancel.isHiddenOrHasHiddenAncestor)
            #expect(scroll.documentVisibleRect.height == height)
        }
    }

    @Test func confirmOnlySelectedTask() throws {
        try withTaskFile { url in
            _ = NSApplication.shared
            let store = try TaskStore(fileURL: url)
            let keep = try store.add("待办")
            let first = try store.add("同名")
            let second = try store.add("同名")
            try store.toggle(first.id)
            try store.toggle(second.id)
            let inbox = TaskInboxView(store: store)
            let window = inbox.makeWindow()
            defer { window.close() }
            let table = try inbox.control("taskTable", NSTableView.self)
            let filter = try inbox.control("taskFilter", NSSegmentedControl.self)
            let delete = try inbox.control("deleteTask", NSButton.self)
            select(filter, 1)
            table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            delete.performClick(nil)
            let cancel = try inbox.control("cancelDelete", NSButton.self)
            #expect(!cancel.isHiddenOrHasHiddenAncestor && store.items.count == 3)
            table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
            #expect(cancel.isHiddenOrHasHiddenAncestor)
            delete.performClick(nil)
            cancel.performClick(nil)
            #expect(store.items.count == 3 && cancel.isHiddenOrHasHiddenAncestor)
            delete.performClick(nil)
            select(filter, 0)
            #expect(cancel.isHiddenOrHasHiddenAncestor)
            select(filter, 1)
            table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
            delete.performClick(nil)
            #expect(try TaskStore(fileURL: url).items.count == 3)
            delete.performClick(nil)
            #expect(table.numberOfRows == 1)
            #expect(store.items.map(\.id) == [keep.id, first.id])
            #expect(try TaskStore(fileURL: url).items == store.items)
        }
    }

    @Test func preserveDraft() throws {
        try withTaskFile { url in
            _ = NSApplication.shared
            let store = try TaskStore(fileURL: url)
            let inbox = TaskInboxView(store: store)
            let window = inbox.makeWindow()
            defer { window.close() }
            inbox.layoutSubtreeIfNeeded()
            let input = try inbox.control("taskInput", NSTextField.self)
            let add = try inbox.control("addTask", NSButton.self)
            #expect(window.makeFirstResponder(input))
            let editor = try #require(input.currentEditor() as? NSTextView)
            editor.setMarkedText("录音", selectedRange: NSRange(location: 2, length: 0),
                                 replacementRange: NSRange(location: 0, length: 0))
            _ = input.sendAction(input.action, to: input.target)
            add.performClick(nil)
            #expect(editor.hasMarkedText() && editor.string == "录音")
            #expect(store.items.isEmpty && !FileManager.default.fileExists(atPath: url.path))
            editor.unmarkText()
            let bytes = Data("外部改动".utf8)
            try bytes.write(to: url)
            add.performClick(nil)
            let status = try inbox.control("taskStatus", Surface.self)
            #expect(status.warning && !status.isHiddenOrHasHiddenAncestor)
            #expect(input.stringValue == "录音" && store.items.isEmpty)
            #expect(try Data(contentsOf: url) == bytes)
        }
    }
}
