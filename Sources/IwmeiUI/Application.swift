import Head

public extension Host {
    // 仅独立应用接管主循环
    @discardableResult static func run(
        policy: NSApplication.ActivationPolicy = .regular,
        present: (@MainActor (NSWindow) -> Void)? = nil,
        window: @escaping @MainActor () -> NSWindow
    ) -> Bool {
        let app = NSApplication.shared
        let previous = app.activationPolicy()
        guard !app.isRunning, app.delegate == nil, policy != .prohibited,
              app.setActivationPolicy(policy) else { return false }
        let session = WindowSession(window: window, present: present)
        app.delegate = session
        withExtendedLifetime(session) { app.run() }
        if app.delegate === session { app.delegate = nil }
        if let menu = session.installedMenu, app.mainMenu === menu { app.mainMenu = nil }
        if previous != policy, app.activationPolicy() == policy { app.setActivationPolicy(previous) }
        return true
    }
}

@MainActor final class WindowSession: NSObject, NSApplicationDelegate {
    private let build: @MainActor () -> NSWindow
    private let present: (@MainActor (NSWindow) -> Void)?
    private(set) var window: NSWindow?
    private(set) weak var installedMenu: NSMenu?

    init(window: @escaping @MainActor () -> NSWindow, present: (@MainActor (NSWindow) -> Void)?) {
        self.build = window
        self.present = present
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard window == nil else { return }
        if NSApp.mainMenu == nil {
            let menu = Host.menu()
            NSApp.mainMenu = menu
            installedMenu = menu
        }
        let window = build()
        window.isReleasedWhenClosed = false
        self.window = window
        NotificationCenter.default.addObserver(self, selector: #selector(closed(_:)),
            name: NSWindow.willCloseNotification, object: window)
        if let present {
            present(window)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
        }
    }

    // 不占用业务方的窗口代理
    @objc private func closed(_ note: Notification) {
        NotificationCenter.default.removeObserver(self, name: note.name, object: note.object)
        window = nil
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
