// 复用系统响应链并绘制品牌表面
@_exported import Head

extension NSView {
    // 读取宿主外观
    var tone: Theme { effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light }

    // 绘制圆角底与细边
    func box(_ rect: CGRect, _ r: CGFloat, _ color: NSColor, _ border: NSColor? = nil) {
        let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: r, yRadius: r)
        color.setFill()
        path.fill()
        if let border { border.setStroke(); path.stroke() }
    }

    // 绘制单行标题
    func lbl(_ title: String, _ color: NSColor, _ rect: CGRect, _ left: CGFloat? = nil) {
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 14), .foregroundColor: color]
        let size = title.size(withAttributes: attrs)
        title.draw(at: CGPoint(x: left ?? round(rect.midX - size.width/2), y: round(rect.midY - size.height/2)), withAttributes: attrs)
    }
}

@MainActor public enum UI {
    // 设置原生标题栏与当前窗口主题
    public static func wndstyl(_ window: NSWindow, _ theme: Theme) {
        window.appearance = NSAppearance(named: theme == .dark ? .darkAqua : .aqua)
        theme.bckdrp(window)
    }

    // 设置控件可用性
    public static func enbl(_ control: NSControl, _ enabled: Bool) {
        control.isEnabled = enabled
        control.needsDisplay = true
    }

    // 创建按钮
    public static func bttn(_ title: String, primary: Bool = false) -> Button {
        let button = Button(title: title, target: nil, action: nil)
        button.kind = primary ? .primary : .secondary
        button.isBordered = false
        return button
    }

    // 创建带图标的分类
    public static func navbtn(_ title: String, _ image: NSImage?) -> Button {
        let button = bttn(title)
        button.kind = .nav
        button.image = image
        button.setAccessibilityLabel(title)
        return button
    }

    // 加载内置矢量图标
    public static func navsvg(_ title: String, settings: Bool) -> Button {
        return navbtn(title, Icons.img(settings))
    }

    // 刷新选中项
    public static func navsel(_ button: Button, _ selected: Bool) {
        button.state = selected ? .on : .off
        button.setAccessibilitySelected(selected)
        button.needsDisplay = true
    }

    // 切换分类时保留各页视图和输入状态
    public static func pages(_ items: [(Button, [NSView])], selected: Button) {
        guard items.contains(where: { $0.0 === selected }) else { return }
        for (button, views) in items {
            let active = button === selected
            navsel(button, active)
            for view in views { view.isHidden = !active }
        }
    }

    // 创建选择控件
    private static func choice(_ title: String, _ kind: Button.Kind) -> Button {
        let button = bttn(title)
        button.setButtonType(.pushOnPushOff)
        button.kind = kind
        button.setAccessibilityRole(.checkBox)
        return button
    }

    // 创建开关
    public static func tggl(_ title: String) -> Button { choice(title, .toggle) }
    // 创建复选框
    public static func chck(_ title: String) -> Button { choice(title, .check) }
    // 创建输入框
    public static func txtin(_ hint: String) -> NSTextField {
        let field = NSTextField(string: "")
        field.placeholderString = hint
        field.setAccessibilityLabel(hint)
        field.isBordered = false
        field.drawsBackground = false
        field.font = .systemFont(ofSize: 14)
        field.usesSingleLineMode = true
        return field
    }
    // 包装已有编辑器，保留调用方的输入代理
    public static func slot(_ field: NSTextField) -> Surface {
        let view = crd()
        view.input = field
        return view
    }

    // 创建卡片
    public static func crd() -> Surface {
        let card = Surface(frame: .zero)
        card.wantsLayer = true
        return card
    }
    // 创建状态条
    public static func stts(_ text: String, warning: Bool = false) -> Surface {
        let view = crd()
        view.message = text
        view.warning = warning
        return view
    }
}

public final class Surface: NSView {
    public var message: String? {
        didSet {
            setAccessibilityElement(message != nil)
            setAccessibilityRole(.staticText)
            setAccessibilityValue(message)
            needsDisplay = true
        }
    }
    public var warning = false { didSet { needsDisplay = true } }
    public var input: NSTextField? {
        didSet {
            guard oldValue !== input else { return }
            editing = input?.currentEditor() != nil
            let center = NotificationCenter.default
            let events = [NSControl.textDidBeginEditingNotification, NSControl.textDidEndEditingNotification]
            if let oldValue {
                for event in events { center.removeObserver(self, name: event, object: oldValue) }
                if oldValue.superview === self { oldValue.removeFromSuperview() }
            }
            if let input {
                addSubview(input)
                for event in events {
                    center.addObserver(self, selector: #selector(fcs(_:)), name: event, object: input)
                }
            }
            needsLayout = true
            needsDisplay = true
        }
    }

    public private(set) var editing = false

    // 跟随共享编辑器的焦点变化
    @objc private func fcs(_ note: Notification) {
        editing = note.name == NSControl.textDidBeginEditingNotification
        needsDisplay = true
    }

    public override var isFlipped: Bool { true }

    public override var wantsUpdateLayer: Bool { message == nil && input == nil }
    private let face = CALayer()
    private let glint = CALayer()
    private let depth = CALayer()

    // 复用圆角卡片和顶缘
    public override func layout() {
        super.layout()
        if let input {
            input.frame = CGRect(x: 12, y: 9, width: max(0, bounds.width-24), height: max(0, bounds.height-18))
        }
        guard wantsUpdateLayer, let layer else {
            face.removeFromSuperlayer()
            depth.removeFromSuperlayer()
            return
        }
        if face.superlayer == nil {
            layer.insertSublayer(depth, at: 0)
            layer.insertSublayer(face, above: depth)
            face.addSublayer(glint)
            face.cornerRadius = 12
            face.borderWidth = 1
            depth.shadowRadius = 3
            depth.shadowOffset = CGSize(width: 0, height: 4)
            face.shadowRadius = 1
            face.shadowOffset = CGSize(width: 0, height: 2)
        }
        face.frame = bounds.insetBy(dx: 4, dy: 4)
        face.shadowPath = CGPath(roundedRect: face.bounds, cornerWidth: 12, cornerHeight: 12, transform: nil)
        depth.frame = face.frame
        depth.shadowPath = face.shadowPath
        glint.frame = CGRect(x: 12, y: 1, width: max(0, face.bounds.width-24), height: 1.5)
    }

    // 更新表面色
    public override func updateLayer() {
        face.backgroundColor = tone.frost.cgColor
        face.shadowColor = tone.shade.cgColor
        depth.shadowColor = tone.shade.cgColor
        depth.shadowOpacity = Float(tone.far)
        face.shadowOpacity = Float(tone.near)
        face.borderColor = tone.line.cgColor
        glint.backgroundColor = tone.lip.cgColor
    }

    // 绘制输入凹槽或提示
    public override func draw(_ dirtyRect: NSRect) {
        let t = tone
        if let message {
            if warning { box(bounds, 8, t.edge) }
            var rect = bounds
            if warning { rect.size.height -= 1 }
            box(rect, 8, t.tint)
            let ink = t == .light ? t.text : (warning ? t.primary : t.hover)
            box(CGRect(x: 12, y: 14, width: 8, height: 8), 4, ink)
            lbl(message, ink, bounds, 28)
        } else if input != nil {
            box(bounds, 8, t.inset, editing ? t.hover : (t == .dark ? t.line : t.muted))
        }
    }
}

public final class Button: NSButton {
    enum Kind { case primary, secondary, nav, toggle, check }
    var kind: Kind = .secondary
    private var hover = false
    private var area: NSTrackingArea?

    // 键盘焦点包围整行，避免系统按模板图标形状描边
    public override var focusRingMaskBounds: NSRect {
        kind == .nav ? bounds : super.focusRingMaskBounds
    }

    // 复用导航行的圆角轮廓
    public override func drawFocusRingMask() {
        guard kind == .nav else { super.drawFocusRingMask(); return }
        NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8).fill()
    }

    // 更新悬浮区域
    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        let next = NSTrackingArea(rect: .zero, options: [.activeInKeyWindow, .inVisibleRect, .mouseEnteredAndExited], owner: self)
        addTrackingArea(next)
        area = next
    }
    // 显示悬浮反馈
    public override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    // 清除悬浮反馈
    public override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }

    // 保留系统按钮事件并重绘各状态
    public override func draw(_ dirtyRect: NSRect) {
        let t = tone
        let on = state == .on
        let hot = hover && isEnabled
        let ink = isEnabled ? t.text : t.muted
        let rect = bounds.offsetBy(dx: 0, dy: isHighlighted ? 1 : 0)
        switch kind {
        case .primary, .secondary:
            let main = kind == .primary
            if !isHighlighted { box(bounds, 18, main ? t.edge : t.line) }
            var top = rect
            top.size.height -= 1.5
            let fill = main ? (hot ? (t == .dark ? t.hover : t.tint) : t.primary)
                : (hot ? (t == .dark ? t.rim : t.field).withAlphaComponent(0.65) : t.card.withAlphaComponent(0.92))
            box(top, 18, isEnabled ? fill : t.field, main ? nil : (hot ? t.hover : t.rim))
            lbl(title, main && isEnabled ? NSColor(srgbRed: 0.08, green: 0.075, blue: 0.075, alpha: 1) : ink, top)
        case .nav:
            if on || hot { box(rect, 8, on && t == .light ? t.tint : t.card) }
            if on { box(CGRect(x: 0, y: 8, width: 4, height: 20), 2, t.accent) }
            if let image {
                let icon = CGRect(x: 14, y: 9, width: 18, height: 18)
                let tinted = NSImage(size: icon.size)
                tinted.lockFocus()
                image.draw(in: CGRect(origin: .zero, size: icon.size))
                (on ? t.accent : t.muted).setFill()
                CGRect(origin: .zero, size: icon.size).fill(using: .sourceIn)
                tinted.unlockFocus()
                tinted.draw(in: icon)
            }
            lbl(title, on ? ink : t.muted, rect, 42)
        case .toggle, .check:
            let toggle = kind == .toggle
            let track = CGRect(x: 1, y: rect.midY-10, width: toggle ? 36 : 20, height: 20)
            box(track, toggle ? 10 : 4, on && isEnabled ? t.accent : t.field, hot ? t.hover : t.rim)
            if toggle {
                box(CGRect(x: on ? 19 : 3, y: rect.midY-8, width: 16, height: 16), 8, .white)
            } else if on { lbl("✓", t == .dark ? t.canvas : .white, track) }
            lbl(title, ink, rect, toggle ? 45 : 29)
        }
    }
}
