@testable import IwmeiUI
import Testing

@MainActor private final class ExistingHost: NSObject, NSApplicationDelegate, NSWindowDelegate {}

@Test @MainActor func preserveExistingHost() {
    let app = NSApplication.shared
    let original = app.delegate, menu = app.mainMenu, policy = app.activationPolicy()
    let host = ExistingHost()
    let custom = NSMenu(title: "已有菜单")
    app.delegate = host
    app.mainMenu = custom
    defer {
        app.delegate = original
        app.mainMenu = menu
    }
    let started = Host.run(policy: policy == .regular ? .accessory : .regular) {
        fatalError("不能接管已有应用")
    }
    #expect(!started)
    #expect(app.delegate === host)
    #expect(app.mainMenu === custom)
    #expect(app.activationPolicy() == policy)
}

@Test @MainActor func singleWindowSession() throws {
    let app = NSApplication.shared
    let original = app.mainMenu
    defer { app.mainMenu = original }
    let delegate = ExistingHost()
    let launch = Notification(name: NSApplication.didFinishLaunchingNotification, object: app)
    for existing in [nil, NSMenu(title: "宿主菜单")] {
        app.mainMenu = existing
        var presentations = 0
        let session = WindowSession(window: {
            let window = existing == nil ? NSWindow() : Host.wnd(NSView())
            if existing == nil { window.isReleasedWhenClosed = true }
            window.delegate = delegate
            return window
        }, present: { _ in presentations += 1 })
        session.applicationDidFinishLaunching(launch)
        session.applicationDidFinishLaunching(launch)
        let window = try #require(session.window)
        #expect(!window.isVisible && presentations == 1)
        #expect(!window.isReleasedWhenClosed)
        #expect(window.delegate === delegate)
        let current = try #require(app.mainMenu)
        if let existing {
            #expect(current === existing && session.installedMenu == nil)
        } else {
            #expect(current === session.installedMenu)
            #expect(current.items.last?.submenu?.items.map(\.keyEquivalent) == ["z", "x", "c", "v", "a"])
        }
        let other = Host.wnd(NSView())
        other.close()
        #expect(session.window === window)
        window.close()
        #expect(session.window == nil)
        #expect(session.applicationShouldTerminateAfterLastWindowClosed(app))
    }
}
