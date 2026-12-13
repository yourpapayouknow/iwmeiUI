import Head

extension UI {
    /// 建议使用 2–5 个短标签。用 UI.on 监听用户操作，直接更新 selectedSegment 不触发回调。
    public static func segments(_ titles: [String], selected: Int = 0) -> NSSegmentedControl {
        let control = NSSegmentedControl(labels: titles, trackingMode: .selectOne, target: nil, action: nil)
        if !titles.isEmpty { control.selectedSegment = titles.indices.contains(selected) ? selected : 0 }
        control.segmentDistribution = .fillEqually
        for (index, title) in titles.enumerated() {
            control.setToolTip(title, forSegment: index)
        }
        return control
    }
}

extension Host {
    /// 新建扁平工具窗口。内容铺满工具栏下的安全区，调用者管理页切换、内边距和可选状态文字。
    public static func compact(_ content: NSView, title: String, navigation: NSSegmentedControl,
                               status: NSTextField? = nil, solid: Bool = false) -> NSWindow {
        let workspace = CompactWorkspace(content, navigation: navigation, status: status)
        let window = wnd(workspace, title: title, solid: solid, unifiedTitlebar: true)
        window.titleVisibility = .hidden
        window.toolbarStyle = .unifiedCompact
        let toolbar = NSToolbar()
        toolbar.delegate = workspace
        toolbar.displayMode = .iconOnly
        toolbar.centeredItemIdentifiers = [CompactWorkspace.pages]
        window.toolbar = toolbar
        return window
    }
}

private final class CompactWorkspace: NSView, NSToolbarDelegate {
    static let pages = NSToolbarItem.Identifier("iwmeiUI.pages")
    private static let info = NSToolbarItem.Identifier("iwmeiUI.status")
    private let navigation: NSSegmentedControl
    private let status: NSTextField?

    init(_ content: NSView, navigation: NSSegmentedControl, status: NSTextField?) {
        self.navigation = navigation
        self.status = status
        super.init(frame: .zero)
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor),
            content.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor)
        ])
        // 最小窗口保留居中分段，过长的状态可悬停查看。
        let minimum = 72 * CGFloat(min(navigation.segmentCount, 5))
        navigation.widthAnchor.constraint(greaterThanOrEqualToConstant: minimum).isActive = true
        navigation.widthAnchor.constraint(lessThanOrEqualToConstant: 420).isActive = true
        status?.usesSingleLineMode = true
        status?.lineBreakMode = .byTruncatingTail
        status?.allowsExpansionToolTips = true
        status?.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        status?.widthAnchor.constraint(lessThanOrEqualToConstant: 148).isActive = true
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        tone.panel.setFill()
        dirtyRect.fill(using: .sourceOver)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        var items: [NSToolbarItem.Identifier] = [.flexibleSpace, Self.pages, .flexibleSpace]
        if status != nil { items.append(Self.info) }
        return items
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: id)
        switch id {
        case Self.pages:
            item.label = "页面"
            item.view = navigation
            item.visibilityPriority = .high
        case Self.info:
            item.label = "状态"
            item.view = status
            item.visibilityPriority = .low
        default:
            return nil
        }
        return item
    }
}
