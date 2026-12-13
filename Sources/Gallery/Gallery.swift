// 展示原生控件并复用分类实例
import IwmeiUI
@_exported import Scene

public final class Gallery: NSView, Sample, NSTextFieldDelegate {
    public var root: NSView { self }
    public override var isFlipped: Bool { true }
    private var model = Model()
    private let home = UI.navsvg("常规", settings: false), edit = UI.navsvg("输入", settings: true)
    private let theme = UI.bttn("浅色模式"), save = UI.bttn("应用", primary: true), reset = UI.bttn("重置")
    private let toggle = UI.tggl("自动同步"), check = UI.chck("保留历史")
    private lazy var options = UI.row([toggle, check])
    private lazy var actions = UI.row([save, reset])
    private let card = UI.crd(), status = UI.stts("已就绪")
    private lazy var slot = UI.slot(input)
    private let input = UI.txtin("项目名称")
    private let heading = NSTextField(labelWithString: "偏好设置")
    private let section = NSTextField(labelWithString: "工作区")

    // 连接原生控件
    public init() {
        super.init(frame: .zero)
        heading.font = .boldSystemFont(ofSize: 22)
        section.font = .boldSystemFont(ofSize: 14)
        theme.widthAnchor.constraint(equalToConstant: 112).isActive = true
        section.heightAnchor.constraint(equalToConstant: 20).isActive = true
        let content = UI.column([section, options, actions, status, slot], in: card)
        content.edgeInsets = NSEdgeInsets(top: 0, left: 0, bottom: 8, right: 0)
        content.setCustomSpacing(12, after: options)
        content.setCustomSpacing(20, after: actions)
        UI.sidebar(in: self, items: [home, edit], title: heading, trailing: theme, pages: [card])
        input.delegate = self
        for button in [home, edit, theme, save, reset, toggle, check] {
            UI.on(button, self) { gallery, sender in gallery.act(sender) }
        }
        showPage(false)
    }
    // 禁止归档初始化
    required init?(coder: NSCoder) { nil }

    // 处理原生动作
    private func act(_ sender: Button) {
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
    // 每次挂载到新窗口时同步已有状态
    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { apply(model, initial: true) }
    }

    // 按变化刷新视图
    public func apply(_ next: Model) {
        apply(next, initial: false)
    }

    // 首次挂载不依赖宿主是否预设外观
    private func apply(_ next: Model, initial: Bool) {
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
        }
        if initial || next.settings != model.settings { showPage(next.settings) }
        if initial || next.enabled != model.enabled { toggle.state = next.enabled ? .on : .off }
        if initial || next.checked != model.checked { check.state = next.checked ? .on : .off }
        var applied = next
        if next.text != model.text, !UI.sync(input, text: next.text) { applied.text = input.stringValue }
        if initial || next.warning != model.warning {
            status.message = next.warning ? "请确认更改" : "已就绪"
            status.warning = next.warning
        }
        model = applied
    }

    private func showPage(_ settings: Bool) {
        UI.pages([(home, [options, actions, status]), (edit, [slot])], selected: settings ? edit : home)
        section.stringValue = settings ? "基本信息" : "工作区"
    }
}
