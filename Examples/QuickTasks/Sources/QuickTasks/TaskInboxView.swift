import IwmeiUI

@MainActor final class TaskInboxView: NSView, NSTableViewDataSource, NSTableViewDelegate {
    private let store: TaskStore
    private var rows: [TaskItem] = []
    private var completed = false
    private var pendingDelete: UUID?
    private let filter = UI.segments(["待办", "已完成"])
    private let count = NSTextField(labelWithString: "")
    private let theme = NSButton(title: "浅色模式", target: nil, action: nil)
    private var palette = Theme.dark
    private let input = UI.txtin("新任务")
    private let add = UI.bttn("添加", primary: true)
    private let table = NSTableView()
    private let empty = NSTextField(labelWithString: "")
    private let emptyIcon = NSImageView()
    private let toggle = UI.bttn("标为完成")
    private let remove = UI.bttn("删除")
    private let cancel = UI.bttn("取消")
    private let status = UI.stts("", warning: true)

    init(store: TaskStore) {
        self.store = store
        super.init(frame: .zero)
        let identifiers: [(NSView, String)] = [
            (filter, "taskFilter"), (theme, "theme"), (count, "taskCount"),
            (input, "taskInput"), (add, "addTask"), (table, "taskTable"), (empty, "emptyState"),
            (toggle, "toggleTask"), (remove, "deleteTask"), (cancel, "cancelDelete"), (status, "taskStatus")
        ]
        for (view, id) in identifiers { view.identifier = .init(id) }
        filter.setAccessibilityLabel("任务筛选")
        count.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        empty.font = .systemFont(ofSize: 14)
        theme.bezelStyle = .circular
        theme.imagePosition = .imageOnly
        let list = makeList()
        let actions = UI.row([UI.slot(input), add, toggle, cancel, remove, theme])
        let stack = NSStackView(views: [actions, status, list])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            actions.widthAnchor.constraint(equalTo: stack.widthAnchor),
            status.widthAnchor.constraint(equalTo: stack.widthAnchor),
            list.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        installEmptyState(over: list)

        UI.on(filter, self) { view, sender in view.reload(completed: sender.selectedSegment == 1) }
        UI.on(input, self) { view, _ in view.submit() }
        UI.on(add, self) { view, _ in view.submit() }
        UI.on(toggle, self) { view, _ in view.toggleRow(view.table.selectedRow) }
        UI.on(remove, self) { view, _ in view.requestDelete() }
        UI.on(cancel, self) { view, _ in view.clearNotice() }
        UI.on(theme, self) { view, _ in
            view.palette = view.palette == .dark ? .light : .dark
            view.applyTheme()
        }
        reload(completed: false)
    }

    required init?(coder: NSCoder) { nil }

    func makeWindow() -> NSWindow {
        Host.compact(self, title: "QuickTasks", navigation: filter, status: count)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        let order: [NSView] = [input, add, toggle, cancel, remove, theme, table, input]
        for (view, next) in zip(order, order.dropFirst()) { view.nextKeyView = next }
        window.initialFirstResponder = input
        applyTheme()
    }

    private func applyTheme() {
        guard let window else { return }
        UI.wndstyl(window, palette)
        theme.title = palette == .dark ? "浅色模式" : "深色模式"
        theme.image = NSImage(systemSymbolName: palette == .dark ? "sun.max" : "moon", accessibilityDescription: nil)
        theme.setAccessibilityLabel(theme.title)
        theme.toolTip = theme.title
        input.textColor = palette.text
        input.placeholderAttributedString = NSAttributedString(string: "输入任务，按回车添加",
                                                               attributes: [.foregroundColor: palette.muted])
        count.textColor = palette.muted
        empty.textColor = palette.muted
        emptyIcon.contentTintColor = palette.accent
        table.enumerateAvailableRowViews { [palette] row, _ in
            (row.view(atColumn: 0) as? TaskRow)?.title.textColor = palette.text
            row.needsDisplay = true
        }
    }

    private func makeList() -> NSScrollView {
        let column = NSTableColumn(identifier: .init("title"))
        column.resizingMask = .autoresizingMask
        table.addTableColumn(column)
        table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
        table.headerView = nil
        table.style = .plain
        table.backgroundColor = .clear
        table.usesAlternatingRowBackgroundColors = false
        table.rowHeight = 40
        table.allowsMultipleSelection = false
        table.allowsEmptySelection = true
        table.delegate = self
        table.dataSource = self
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.contentView.drawsBackground = false
        scroll.contentView.backgroundColor = .clear
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.documentView = table
        return scroll
    }

    private func installEmptyState(over list: NSView) {
        emptyIcon.symbolConfiguration = .init(pointSize: 34, weight: .regular)
        emptyIcon.setAccessibilityElement(false)
        for view in [emptyIcon, empty] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            view.centerXAnchor.constraint(equalTo: list.centerXAnchor).isActive = true
        }
        emptyIcon.bottomAnchor.constraint(equalTo: list.centerYAnchor, constant: 4).isActive = true
        empty.topAnchor.constraint(equalTo: emptyIcon.bottomAnchor, constant: 12).isActive = true
    }

    private func reload(completed: Bool, selecting id: UUID? = nil) {
        clearNotice()
        self.completed = completed
        filter.selectedSegment = completed ? 1 : 0
        table.deselectAll(nil)
        rows = store.items.filter { $0.isDone == completed }
        let finished = completed ? rows.count : store.items.count - rows.count
        count.stringValue = "待办 \(store.items.count - finished) · 已完成 \(finished)"
        toggle.title = completed ? "恢复待办" : "标为完成"
        table.setAccessibilityLabel(completed ? "已完成的任务" : "待办任务")
        empty.stringValue = completed ? "完成的任务会显示在这里" : "暂无待办事项"
        emptyIcon.image = NSImage(systemSymbolName: completed ? "checkmark.circle" : "tray", accessibilityDescription: nil)
        empty.isHidden = !rows.isEmpty
        emptyIcon.isHidden = !rows.isEmpty
        table.reloadData()
        if let id, let index = rows.firstIndex(where: { $0.id == id }) {
            table.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
            table.scrollRowToVisible(index)
        }
        updateSelection()
    }

    private func submit() {
        guard (input.currentEditor() as? NSTextView)?.hasMarkedText() != true else { return }
        do {
            let item = try store.add(input.stringValue)
            UI.sync(input, text: "")
            reload(completed: false, selecting: item.id)
            window?.makeFirstResponder(input)
        } catch { showError(error) }
    }

    private func toggleRow(_ row: Int) {
        guard rows.indices.contains(row) else { return }
        do {
            try store.toggle(rows[row].id)
            reload(completed: completed)
        } catch {
            table.reloadData()
            showError(error)
        }
    }

    private func requestDelete() {
        let row = table.selectedRow
        guard rows.indices.contains(row) else { return }
        let id = rows[row].id
        guard pendingDelete == id else {
            pendingDelete = id
            remove.title = "确认删除"
            cancel.isHidden = false
            status.message = "确定删除选中的任务？此操作无法撤销。"
            status.isHidden = false
            layoutSubtreeIfNeeded()
            table.scrollRowToVisible(row)
            return
        }
        if let event = NSApp.currentEvent, event.type == .leftMouseUp, event.clickCount > 1 { return }
        do {
            try store.delete(id)
            reload(completed: completed)
        } catch { showError(error) }
    }

    private func clearNotice() {
        pendingDelete = nil
        remove.title = "删除"
        cancel.isHidden = true
        status.isHidden = true
    }

    private func showError(_ error: Error) {
        clearNotice()
        status.message = (error as? TaskStore.Failure)?.errorDescription ?? "无法保存，请检查文件权限和剩余空间。"
        status.isHidden = false
    }

    private func updateSelection() {
        let selected = rows.indices.contains(table.selectedRow)
        UI.enbl(toggle, selected)
        UI.enbl(remove, selected)
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        if pendingDelete != nil { clearNotice() }
        updateSelection()
    }

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let id = NSUserInterfaceItemIdentifier("taskSelection")
        let view = tableView.makeView(withIdentifier: id, owner: self) as? TaskSelection ?? TaskSelection()
        view.identifier = id
        view.backgroundColor = .clear
        return view
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("taskRow")
        let cell: TaskRow
        if let reused = tableView.makeView(withIdentifier: id, owner: self) as? TaskRow {
            cell = reused
        } else {
            cell = TaskRow(frame: .zero)
            cell.identifier = id
            UI.on(cell.check, self) { view, box in view.toggleRow(view.table.row(for: box)) }
        }
        let item = rows[row]
        cell.title.stringValue = item.title
        cell.title.toolTip = item.title
        cell.title.textColor = palette.text
        cell.check.state = item.isDone ? .on : .off
        cell.check.setAccessibilityLabel(item.title)
        cell.check.cell?.setAccessibilityLabel(item.title)
        return cell
    }
}

private final class TaskSelection: NSTableRowView {
    override var interiorBackgroundStyle: NSView.BackgroundStyle { .normal }

    override func drawSelection(in dirtyRect: NSRect) {
        let theme: Theme = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light
        let rect = bounds.insetBy(dx: 0.5, dy: 2.5)
        let radius = Theme.fieldRadius
        theme.selection.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        theme.accent.setFill()
        let mark = CGRect(x: 3.5, y: rect.midY - 9.5, width: 3, height: 19)
        NSBezierPath(roundedRect: mark, xRadius: 1.5, yRadius: 1.5).fill()
    }
}

private final class TaskRow: NSTableCellView {
    let check = UI.chck("")
    let title = NSTextField(labelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        title.font = .systemFont(ofSize: 14)
        title.lineBreakMode = .byTruncatingTail
        check.setContentHuggingPriority(.required, for: .horizontal)
        title.setContentHuggingPriority(.defaultLow, for: .horizontal)
        title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let row = UI.row([check, title], spacing: 12)
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4)
        ])
        textField = title
    }

    required init?(coder: NSCoder) { nil }
}
