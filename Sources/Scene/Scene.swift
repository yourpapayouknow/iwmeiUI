// 共享对照场景的原生窗口
@_exported import Head
@MainActor public enum Scene {
    // 设置标准窗口与可降级材质
    public static func wnd(_ view: NSView) -> NSWindow {
        let rect = CGRect(x: 0, y: 0, width: 1080, height: 620)
        let window = NSWindow(contentRect: rect, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = "iwmeiUI"
        window.contentMinSize = CGSize(width: 760, height: 480)
        let effect = NSVisualEffectView(frame: rect)
        effect.material = .sidebar
        effect.blendingMode = .behindWindow
        effect.state = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? .inactive : .active
        window.contentView = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? NSView(frame: rect) : effect
        view.frame = rect
        view.autoresizingMask = [.width, .height]
        window.contentView?.addSubview(view)
        window.center()
        return window
    }
}

// 定义两端共享的状态变更序列
public struct Model {
    public var light = false, settings = false, enabled = true, checked = false, warning = false
    public var text = ""
    public init() {}
    // 每一轮覆盖反馈、选择、输入和主题
    public mutating func step(_ index: Int) {
        switch index % 12 {
        case 0, 4: warning.toggle()
        case 1, 3: enabled.toggle()
        case 2: checked.toggle()
        case 5, 10: settings.toggle()
        case 6, 8: text = "项目\(index)"
        case 7, 11: light.toggle()
        default: text = ""
        }
    }
}

@MainActor public protocol Sample: AnyObject {
    var root: NSView { get }
    func apply(_ model: Model)
}

// 读取本进程累计CPU秒数及驻留字节
private func stats() -> (Double, UInt64) {
    var info = proc_taskinfo()
    let n = Int32(MemoryLayout.size(ofValue: info))
    guard proc_pidinfo(getpid(), PROC_PIDTASKINFO, 0, &info, n) == n else { exit(2) }
    var usage = rusage()
    guard getrusage(RUSAGE_SELF, &usage) == 0 else { exit(3) }
    let cpu = Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec)
        + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec)/1e6
    return (cpu, info.pti_resident_size)
}

@MainActor public final class Runner: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var sample: (any Sample)!
    private var model = Model()
    private var tick = -60
    private var start = 0.0, idle = 0.0, wall = 0.0
    private var memory = [UInt64]()
    private var mode = ""

    // 启动交互或自动测量
    public static func run(_ mode: String, _ build: () -> any Sample) {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let runner = Runner()
        runner.mode = mode
        runner.sample = build()
        app.delegate = runner
        withExtendedLifetime(runner) { app.run() }
    }

    // 安装应用与编辑菜单
    private func menu() {
        let bar = NSMenu()
        for (name, items) in [("应用", [("退出", "terminate:", "q")]),
                              ("编辑", [("撤销", "undo:", "z"), ("剪切", "cut:", "x"), ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a")])] {
            let sub = NSMenu(title: name)
            bar.addItem(withTitle: name, action: nil, keyEquivalent: "").submenu = sub
            for (title, action, key) in items {
                sub.addItem(withTitle: title, action: NSSelectorFromString(action), keyEquivalent: key)
            }
        }
        NSApp.mainMenu = bar
    }

    // 展示窗口并按需启动时钟
    public func applicationDidFinishLaunching(_ notification: Notification) {
        menu()
        window = Scene.wnd(sample.root)
        model.light = mode == "light"
        sample.apply(model)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        if !mode.isEmpty {
            Timer.scheduledTimer(timeInterval: 1.0/30, target: self, selector: #selector(pulse), userInfo: nil, repeats: true)
        }
    }

    // 随最后一个窗口关闭
    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // 等待首帧后截取内容
    private func snap() {
        let view = sample.root
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(4) }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { exit(5) }
        do { try data.write(to: URL(fileURLWithPath: ".build/\(ProcessInfo.processInfo.processName)-\(mode).png")) }
        catch { exit(6) }
        NSApp.terminate(nil)
    }

    // 预热一秒、空闲一秒、交互四秒
    @objc private func pulse() {
        defer { tick += 1 }
        if tick < -30 { return }
        guard window.occlusionState.contains(.visible) else { exit(7) }
        if mode != "bench" { snap(); return }
        let (cpu, rss) = stats()
        if tick == -30 { start = cpu }
        if tick == 0 {
            idle = cpu - start
            start = cpu
            wall = ProcessInfo.processInfo.systemUptime
        }
        if tick < 0 { return }
        if tick > 0 { memory.append(rss) }
        if tick == 120 {
            let elapsed = ProcessInfo.processInfo.systemUptime - wall
            print("\(idle),\(cpu-start),\(memory.sorted()[60]),\(memory.max()!),\(elapsed),\(tick)")
            fflush(nil)
            NSApp.terminate(nil)
            return
        }
        model.step(tick)
        sample.apply(model)
    }
}
