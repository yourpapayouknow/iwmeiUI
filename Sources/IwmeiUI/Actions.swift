import Head

private extension NSTextField {
    var composing: Bool { (currentEditor() as? NSTextView)?.hasMarkedText() == true }
}

@MainActor private final class ActionTarget: NSObject {
    static var key: UInt8 = 0
    let perform: (NSControl) -> Void

    init(_ perform: @escaping (NSControl) -> Void) { self.perform = perform }

    @objc func invoke(_ sender: NSControl) {
        guard sender.isEnabled, (sender as? NSTextField)?.composing != true else { return }
        perform(sender)
    }
}

extension UI {
    // 替换原生动作，回调通过参数访问弱持有的宿主
    public static func on<Control: NSControl, Owner: AnyObject>(
        _ control: Control, _ owner: Owner,
        _ perform: @escaping @MainActor (Owner, Control) -> Void
    ) {
        let target = ActionTarget { [weak owner] sender in
            guard let owner, let sender = sender as? Control else { return }
            perform(owner, sender)
        }
        objc_setAssociatedObject(control, &ActionTarget.key, target, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        if let field = control as? NSTextField { field.cell?.sendsActionOnEndEditing = false }
        control.target = target
        control.action = #selector(ActionTarget.invoke(_:))
    }

    // 组合输入期间保留原编辑器内容
    @discardableResult public static func sync(_ field: NSTextField, text: String) -> Bool {
        guard !field.composing else { return false }
        if field.stringValue != text { field.stringValue = text }
        return true
    }
}
