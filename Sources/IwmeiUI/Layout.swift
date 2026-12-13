import Head

// 分区着色，不遮挡全窗材质
private final class SidebarFill: NSView {
    var split: CGFloat = 240

    override func draw(_ dirtyRect: NSRect) {
        let regions = bounds.divided(atDistance: split, from: .minXEdge)
        tone.wash.setFill()
        regions.slice.fill(using: .sourceOver)
        tone.panel.setFill()
        regions.remainder.fill(using: .sourceOver)
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

extension UI {
    /// 固定侧栏与标题；各页高度由自身固有尺寸或内部纵向约束（如 UI.column）决定。
    public static func sidebar(in root: NSView, items: [Button], title: NSView,
                               trailing: NSView? = nil, pages: [NSView], width: CGFloat = 240) {
        let fill = SidebarFill(frame: root.bounds)
        fill.split = width
        fill.autoresizingMask = [.width, .height]
        root.addSubview(fill, positioned: .below, relativeTo: nil)
        func attach(_ view: NSView) {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }
        attach(title)
        let preferredTop = title.topAnchor.constraint(equalTo: root.topAnchor, constant: 32)
        preferredTop.priority = .defaultHigh
        var top = title.topAnchor
        for item in items {
            attach(item)
            NSLayoutConstraint.activate([
                item.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 16),
                item.topAnchor.constraint(equalTo: top, constant: item === items.first ? 0 : 8),
                item.widthAnchor.constraint(equalToConstant: width - 32)
            ])
            top = item.bottomAnchor
        }
        if let trailing {
            attach(trailing)
            trailing.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -36).isActive = true
            trailing.topAnchor.constraint(equalTo: title.topAnchor, constant: -4).isActive = true
        }
        NSLayoutConstraint.activate([
            preferredTop,
            title.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: width + 36),
            title.topAnchor.constraint(greaterThanOrEqualTo: root.safeAreaLayoutGuide.topAnchor, constant: 12),
            title.heightAnchor.constraint(greaterThanOrEqualToConstant: 32),
            title.trailingAnchor.constraint(lessThanOrEqualTo: trailing?.leadingAnchor ?? root.trailingAnchor,
                                            constant: trailing == nil ? -36 : -16)
        ])
        for page in pages {
            attach(page)
            let margin: CGFloat = page is Surface ? 32 : 36
            NSLayoutConstraint.activate([
                page.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: width + margin),
                page.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -margin),
                page.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 20)
            ])
        }
    }

    // 系统按固有尺寸和拥抱优先级分配行内空间
    public static func row(_ views: [NSView], spacing: CGFloat = 8) -> NSStackView {
        let row = NSStackView(views: views)
        row.distribution = .fill
        row.alignment = .centerY
        row.spacing = spacing
        return row
    }

    // 卡片外缘另留四点阴影
    @discardableResult public static func column(_ views: [NSView], in card: Surface,
                                                 spacing: CGFloat = 8, padding: CGFloat = 16) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.distribution = .fill
        stack.spacing = spacing
        card.addSubview(stack)
        let inset = padding + 4
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: inset),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -inset),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: inset),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -inset)
        ])
        return stack
    }
}
