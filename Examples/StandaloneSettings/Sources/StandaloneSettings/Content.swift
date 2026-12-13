import IwmeiUI

@MainActor final class SettingsContent: NSView, NSTextFieldDelegate {
    private let projectNav = UI.navsvg("项目", settings: false)
    private let preferencesNav = UI.navsvg("偏好", settings: true)
    private let projectPage = UI.crd(), preferencesPage = UI.crd()
    private let heading = NSTextField(labelWithString: "项目设置")
    private let label = NSTextField(labelWithString: "项目名称")
    private let name = UI.txtin("项目名称")
    private lazy var slot = UI.slot(name)
    private let apply = UI.bttn("应用", primary: true)
    private let status = UI.stts("尚未应用")
    private let trim = UI.chck("应用时去掉首尾空格")
    private let theme = UI.tggl("浅色模式")

    init() {
        super.init(frame: .zero)
        heading.font = .boldSystemFont(ofSize: 22)
        label.font = .boldSystemFont(ofSize: 14)
        let entry = UI.row([slot, apply])
        UI.column([label, entry, status], in: projectPage).setCustomSpacing(16, after: entry)
        UI.column([trim, theme], in: preferencesPage)
        UI.sidebar(in: self, items: [projectNav, preferencesNav], title: heading, pages: [projectPage, preferencesPage])
        projectNav.identifier = .init("projectNav")
        preferencesNav.identifier = .init("preferencesNav")
        projectPage.identifier = .init("projectPage")
        preferencesPage.identifier = .init("preferencesPage")
        name.identifier = .init("name")
        apply.identifier = .init("apply")
        status.identifier = .init("status")
        trim.identifier = .init("trim")
        theme.identifier = .init("theme")

        for button in [projectNav, preferencesNav] {
            UI.on(button, self) { content, sender in content.selectPage(sender) }
        }
        name.delegate = self
        UI.on(name, self) { content, _ in content.submit() }
        UI.on(apply, self) { content, _ in content.submit() }
        trim.state = .on
        UI.on(theme, self) { content, _ in content.refreshTheme() }
        selectPage(projectNav)
    }

    required init?(coder: NSCoder) { nil }

    private func selectPage(_ sender: Button) {
        UI.pages([(projectNav, [projectPage]), (preferencesNav, [preferencesPage])], selected: sender)
        heading.stringValue = sender === projectNav ? "项目设置" : "使用偏好"
    }

    func controlTextDidChange(_ notification: Notification) {
        guard status.message != "尚未应用" else { return }
        status.warning = false
        status.message = "尚未应用"
    }

    private func submit() {
        guard !projectPage.isHidden, (name.currentEditor() as? NSTextView)?.hasMarkedText() != true else { return }
        let draft = name.stringValue
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        status.warning = trimmed.isEmpty
        status.message = trimmed.isEmpty ? "请输入项目名称" : "已应用项目名称"
        if !trimmed.isEmpty { window?.title = trim.state == .on ? trimmed : draft }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        refreshTheme()
    }

    private func refreshTheme() {
        guard let window else { return }
        let palette: Theme = theme.state == .on ? .light : .dark
        UI.wndstyl(window, palette)
        for field in [heading, label, name] { field.textColor = palette.text }
        name.placeholderAttributedString = NSAttributedString(string: "例如：春季歌单", attributes: [.foregroundColor: palette.muted])
        for view in [projectPage, preferencesPage, slot, status] { view.needsDisplay = true }
    }

}
