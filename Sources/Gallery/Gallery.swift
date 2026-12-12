// 展示原生控件并复用分类实例
import IwmeiUI
@_exported import Scene

public final class Gallery: NSView, Sample, NSTextFieldDelegate {
    public var root: NSView { self }
    public override var isFlipped: Bool { true }
    public override var wantsUpdateLayer: Bool { true }
    // 更新背景色并保留已有图层
    public override func updateLayer() {
        let t: Theme = model.light ? .light : .dark
        layer?.backgroundColor = t.wash.cgColor
        pane.backgroundColor = t.panel.cgColor
    }
    private var model = Model()
    private let pane = CALayer()
    private let home = UI.navsvg("常规", settings: false), edit = UI.navsvg("输入", settings: true)
    private let theme = UI.bttn("浅色模式"), save = UI.bttn("应用", primary: true), reset = UI.bttn("重置")
    private let toggle = UI.tggl("自动同步"), check = UI.chck("保留历史")
    private let card = UI.crd(), status = UI.stts("已就绪"), slot = UI.crd()
    private let input = UI.txtin("项目名称")
    private let heading = NSTextField(labelWithString: "偏好设置")
    private let section = NSTextField(labelWithString: "工作区")

    // 连接原生控件
    public init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(pane)
        heading.font = .boldSystemFont(ofSize: 22)
        section.font = .boldSystemFont(ofSize: 14)
        for view in [home, edit, theme, heading, card] { addSubview(view) }
        for view in [section, save, reset, toggle, check, status, slot] { card.addSubview(view) }
        slot.addSubview(input)
        slot.input = input
        input.delegate = self
        for button in [home, edit, theme, save, reset, toggle, check] {
            button.target = self
            button.action = #selector(act(_:))
        }
    }
    // 禁止归档初始化
    required init?(coder: NSCoder) { nil }

    // 处理原生动作
    @objc private func act(_ sender: Button) {
        var next = model
        switch sender {
        case home: next.settings = false
        case edit: next.settings = true
        case theme: next.light.toggle()
        case save: next.warning.toggle()
        case reset: next = Model(); next.light = model.light
        case toggle: next.enabled = sender.state == .on
        case check: next.checked = sender.state == .on
        default: return
        }
        apply(next)
    }
    // 保留输入法编辑状态
    public func controlTextDidChange(_ obj: Notification) { model.text = input.stringValue }
    // 显示焦点
    public func controlTextDidBeginEditing(_ obj: Notification) { slot.needsDisplay = true }
    // 清除焦点
    public func controlTextDidEndEditing(_ obj: Notification) { slot.needsDisplay = true }

    // 按变化刷新视图
    public func apply(_ next: Model) {
        let initial = window?.appearance == nil
        if initial || next.light != model.light, let window {
            let t: Theme = next.light ? .light : .dark
            UI.wndstyl(window, t)
            theme.title = next.light ? "深色模式" : "浅色模式"
            heading.textColor = t.text
            section.textColor = t.text
            input.textColor = t.text
            input.placeholderAttributedString = NSAttributedString(string: "项目名称", attributes: [.foregroundColor: t.muted])
            card.needsDisplay = true
            slot.needsDisplay = true
            needsDisplay = true
        }
        if initial || next.settings != model.settings {
            UI.navsel(home, !next.settings)
            UI.navsel(edit, next.settings)
            for view in [save, reset, toggle, check, status] { view.isHidden = next.settings }
            section.stringValue = next.settings ? "基本信息" : "工作区"
            slot.isHidden = !next.settings
            needsLayout = true
        }
        if initial || next.enabled != model.enabled { toggle.state = next.enabled ? .on : .off }
        if initial || next.checked != model.checked { check.state = next.checked ? .on : .off }
        if next.text != model.text { input.stringValue = next.text }
        if initial || next.warning != model.warning {
            status.message = next.warning ? "请确认更改" : "已就绪"
            status.warning = next.warning
        }
        model = next
    }


    // 排列固定导航和弹性内容
    public override func layout() {
        super.layout()
        pane.frame = CGRect(x: 240, y: 0, width: max(0, bounds.width-240), height: bounds.height)
        let w = max(448, bounds.width-312)
        home.frame = CGRect(x: 16, y: 32, width: 208, height: 36)
        edit.frame = home.frame.offsetBy(dx: 0, dy: 44)
        heading.frame = CGRect(x: 276, y: 32, width: 200, height: 32)
        theme.frame = CGRect(x: bounds.width-148, y: 28, width: 112, height: 36)
        card.frame = CGRect(x: 272, y: 84, width: w+8, height: model.settings ? 116 : 216)
        section.frame = CGRect(x: 20, y: 20, width: 200, height: 20)
        toggle.frame = CGRect(x: 20, y: 48, width: 132, height: 34)
        check.frame = CGRect(x: 160, y: 48, width: 132, height: 34)
        save.frame = CGRect(x: 20, y: 96, width: 96, height: 36)
        reset.frame = save.frame.offsetBy(dx: 104, dy: 0)
        status.frame = CGRect(x: 20, y: 152, width: w-32, height: 36)
        slot.frame = CGRect(x: 20, y: 52, width: w-32, height: 38)
        input.frame = CGRect(x: 12, y: 9, width: w-56, height: 20)
    }
}
