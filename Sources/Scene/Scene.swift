// 共享对照场景的原生窗口
@_exported import Head
@MainActor public enum Scene {
    // 设置标准窗口与可降级材质
    public static func wnd(_ view: NSView, solid: Bool = false) -> NSWindow {
        let rect = CGRect(x: 0, y: 0, width: 1080, height: 620)
        let window = NSWindow(contentRect: rect, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = "iwmeiUI"
        window.contentMinSize = CGSize(width: 760, height: 480)
        if solid || NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency {
            window.contentView = NSView(frame: rect)
        } else {
            let effect = NSVisualEffectView(frame: rect)
            effect.material = .sidebar
            effect.blendingMode = .behindWindow
            effect.state = .active
            window.contentView = effect
        }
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
    private var idleRSS: UInt64 = 0, idleFoot: UInt64 = 0
    private var footprint = [UInt64]()
    private var mode = ""
    private var destination: CGDirectDisplayID?
    private var primary = false

    // 自动测试没有安全的扩展屏时立即退出
    private func abortTest() -> Never {
        window?.orderOut(nil)
        FileHandle.standardError.write(Data("请通过 IWMEI_TEST_DISPLAY 指定可用扩展屏编号或 main。\n".utf8))
        exit(16)
    }

    // 重新检查实际窗口位置及显示器连接
    @objc private func checkScreen(_ note: Notification? = nil) {
        guard let id = destination, let screen = TestDisplay.screen(id, primary: primary),
              screen.visibleFrame.contains(window.frame), window.screen == screen else {
            abortTest()
        }
    }

    // 在独立进程中测量未显示窗口的构造成本
    public static func inspect(_ build: () -> any Sample) {
        let runner = Runner()
        var bytes = [UInt64]()
        bytes.reserveCapacity(10)
        bytes.append(runner.phys())
        autoreleasepool {
            let app = NSApplication.shared
            bytes.append(runner.phys())
            guard app.setActivationPolicy(.accessory), !app.isActive else { exit(14) }
            bytes.append(runner.phys())
            runner.menu()
            bytes.append(runner.phys())
            runner.sample = build()
            bytes.append(runner.phys())
            let root = runner.sample.root
            bytes.append(runner.phys())
            runner.window = Scene.wnd(root)
            bytes.append(runner.phys())
            runner.sample.apply(runner.model)
            bytes.append(runner.phys())
            root.layoutSubtreeIfNeeded()
            bytes.append(runner.phys())
        }
        guard !runner.window.isVisible, !NSApp.isActive else { exit(15) }
        bytes.append(runner.phys())
        print(bytes.map(String.init).joined(separator: ","))
    }

    // 启动交互或自动测量
    public static func run(_ mode: String, _ build: () -> any Sample) {
        let runner = Runner()
        runner.mode = mode
        runner.mark("entry")
        let app = NSApplication.shared
        runner.mark("application")
        if mode.isEmpty {
            app.setActivationPolicy(.regular)
        } else {
            guard let value = ProcessInfo.processInfo.environment["IWMEI_TEST_DISPLAY"] else { runner.abortTest() }
            runner.primary = value == "main"
            guard let id = runner.primary ? CGMainDisplayID() : CGDirectDisplayID(value),
                  TestDisplay.screen(id, primary: runner.primary) != nil,
                  app.setActivationPolicy(.accessory) else { runner.abortTest() }
            runner.destination = id
        }
        runner.mark("activation")
        runner.sample = build()
        runner.mark("model")
        app.delegate = runner
        withExtendedLifetime(runner) { app.run() }
    }

    // 按启动边界记录物理占用
    private func mark(_ stage: String) {
        if mode == "stages" || mode == "profile" { print(stage, phys(), separator: ",") }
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
        mark("launched")
        menu()
        mark("menu")
        window = Scene.wnd(sample.root, solid: mode == "solid")
        mark("window")
        model.light = mode == "light"
        model.settings = mode == "input"
        sample.apply(model)
        mark("theme")
        if let id = destination {
            guard let screen = TestDisplay.screen(id, primary: primary),
                  let origin = TestDisplay.origin(window.frame.size, in: screen.visibleFrame) else { abortTest() }
            window.setFrameOrigin(origin)
            checkScreen()
            let center = NotificationCenter.default
            center.addObserver(self, selector: #selector(checkScreen(_:)), name: NSApplication.didChangeScreenParametersNotification, object: nil)
            center.addObserver(self, selector: #selector(checkScreen(_:)), name: NSWindow.didChangeScreenNotification, object: window)
            window.level = .floating
            window.orderFrontRegardless()
            checkScreen()
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        mark("ordered")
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

    // 获取系统计费物理占用
    private func phys() -> UInt64 {
        var usage = rusage_info_v2()
        let result = withUnsafeMutablePointer(to: &usage) { ptr in
            ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(getpid(), RUSAGE_INFO_V2, $0)
            }
        }
        guard result == 0 else { exit(9) }
        return usage.ri_phys_footprint
    }

    private var gpu: MTLDevice?
    private var queue: MTLCommandQueue?

    // 测量同一空窗口首次提交的增量
    private func probe() {
        print("before", stats().1, phys())
        guard let device = MTLCreateSystemDefaultDevice(), let commands = device.makeCommandQueue() else { exit(10) }
        gpu = device
        queue = commands
        let layer = CAMetalLayer()
        layer.device = device
        layer.pixelFormat = .bgra8Unorm
        layer.maximumDrawableCount = 2
        layer.framebufferOnly = true
        let view = sample.root
        layer.frame = view.bounds
        layer.drawableSize = view.convertToBacking(view.bounds).size
        view.wantsLayer = true
        view.layer?.addSublayer(layer)
        print("device", stats().1, phys(), layer.drawableSize)
        guard let frame = layer.nextDrawable(), let command = commands.makeCommandBuffer() else { exit(11) }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = frame.texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0.08, 0.075, 0.075, 1)
        guard let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { exit(12) }
        encoder.endEncoding()
        command.present(frame)
        command.commit()
        command.waitUntilCompleted()
        guard command.status == .completed else { exit(13) }
    }

    // 预热一秒、空闲一秒、交互四秒
    @objc private func pulse() {
        defer { tick += 1 }
        if tick < -30 { return }
        guard window.occlusionState.contains(.visible) else { print("不可见", tick, window.isVisible, window.isMiniaturized); exit(7) }
        // 同一界面持续静置，供外部读取内存分类
        if mode == "profile" {
            if tick % 30 == 0 { mark("second-\(tick / 30 + 2)") }
            if tick == 240 { NSApp.terminate(nil) }
            return
        }
        if mode == "stages" {
            if tick == -30 { mark("visible") }
            if tick == 0 { mark("idle"); NSApp.terminate(nil) }
            return
        }
        if mode == "metal" {
            if tick == 0 { probe() }
            if tick == 30 {
                print("present", stats().1, phys(), gpu?.currentAllocatedSize ?? 0)
                NSApp.terminate(nil)
            }
            return
        }
        if (mode == "shell" || mode == "solid") && tick == 0 {
            print(mode, stats().1, phys())
            NSApp.terminate(nil)
            return
        }
        if mode != "bench" && mode != "shell" && mode != "solid" { snap(); return }
        let (cpu, rss) = stats()
        if tick == -30 { start = cpu }
        if tick == 0 {
            idle = cpu - start
            idleRSS = rss
            idleFoot = phys()
            start = cpu
            wall = ProcessInfo.processInfo.systemUptime
        }
        if tick < 0 { return }
        if tick > 0 { memory.append(rss); footprint.append(phys()) }
        if tick == 120 {
            let elapsed = ProcessInfo.processInfo.systemUptime - wall
            print("\(idle),\(cpu-start),\(memory.sorted()[60]),\(memory.max()!),\(elapsed),\(idleRSS),\(idleFoot),\(footprint.sorted()[60]),\(tick)")
            fflush(nil)
            NSApp.terminate(nil)
            return
        }
        model.step(tick)
        sample.apply(model)
    }
}

// 测量无控件的标准窗口
@MainActor public final class Shell: Sample {
    public let root = NSView()
    public init() {}
    // 保持与展示版相同的初始外观
    public func apply(_ model: Model) {
        root.window?.appearance = NSAppearance(named: .darkAqua)
        if let window = root.window { Theme.dark.bckdrp(window) }
    }
}
