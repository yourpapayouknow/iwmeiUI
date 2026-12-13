// 隔离层、窗口和帧对象的生命周期
import Head

private final class Watch {
    weak var window: NSWindow?
    weak var layer: CAMetalLayer?
}

@main @MainActor final class Trial: NSObject, NSApplicationDelegate {
    private var mode = "pool"
    private var device: MTLDevice?
    private var queue: MTLCommandQueue?
    private var screen: NSScreen!
    private var backdrop: NSWindow?
    private var window: NSWindow?
    private var layer: CAMetalLayer?
    private var windows = [Watch]()
    private var frames = [FrameWatch]()
    private var tick = 0
    private var waiting = 0
    private var closeAt = 0
    private var last = 0
    private let limit = 100

    // 仅使用明确允许的主屏，不改变显示设置
    static func main() {
        let args = CommandLine.arguments
        guard args.count == 2, ["pool", "event", "scope", "detach"].contains(args[1]),
              ProcessInfo.processInfo.environment["IWMEI_TEST_DISPLAY"] == "main" else { exit(16) }
        let app = NSApplication.shared
        guard app.setActivationPolicy(.accessory) else { exit(16) }
        let trial = Trial()
        trial.mode = args[1]
        app.delegate = trial
        withExtendedLifetime(trial) { app.run() }
    }

    // 记录系统占用、设备分配和所有仍存活的弱引用
    private func log(_ stage: String) {
        let rss = stats().1
        let bytes = phys()
        let allocated = device?.currentAllocatedSize ?? 0
        let w = windows.filter { $0.window != nil }.count
        let l = windows.filter { $0.layer != nil }.count
        // 同一个纹理可被多个帧复用，按对象身份去重
        let d = Set(frames.compactMap { $0.drawable.map(ObjectIdentifier.init) }).count
        let t = Set(frames.compactMap { $0.texture.map(ObjectIdentifier.init) }).count
        let c = Set(frames.compactMap { $0.command.map(ObjectIdentifier.init) }).count
        print(stage, windows.count, frames.count, bytes, rss, allocated, w, l, d, t, c, separator: ",")
        fflush(nil)
    }

    // 使用相同底色，避免窗口开关时闪白
    private func blank() -> NSWindow {
        let size = CGSize(width: 1080, height: 620)
        guard let point = TestDisplay.origin(size, in: screen.visibleFrame) else { exit(16) }
        let win = NSWindow(contentRect: CGRect(origin: point, size: size), styleMask: .borderless,
                           backing: .buffered, defer: false)
        win.isReleasedWhenClosed = false
        win.hasShadow = false
        win.ignoresMouseEvents = true
        win.animationBehavior = .none
        win.backgroundColor = NSColor(srgbRed: 0.08, green: 0.075, blue: 0.075, alpha: 1)
        win.level = .floating
        return win
    }

    // 构造仅带清屏图层的窗口
    private func open() {
        guard let device, let screen, TestDisplay.screen(CGMainDisplayID(), primary: true) == screen else { exit(16) }
        let win = blank()
        guard let view = win.contentView else { exit(17) }
        let metal = ClearPass.attach(device, view)
        if windows.isEmpty {
            FileHandle.standardError.write(Data("pixels=\(metal.drawableSize)\n".utf8))
        }
        let watch = Watch()
        watch.layer = metal
        watch.window = win
        windows.append(watch)
        window = win
        layer = metal
        win.orderFrontRegardless()
        log("open")
    }

    // 关闭后清空应用持有的强引用
    private func close() {
        if mode == "detach" { layer?.removeFromSuperlayer() }
        window?.close()
        layer = nil
        window = nil
        closeAt = tick
    }

    // 记录首帧前后的开销
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let main = TestDisplay.screen(CGMainDisplayID(), primary: true) else { exit(16) }
        screen = main
        windows.reserveCapacity(limit)
        frames.reserveCapacity(limit + 120)
        print("phase,cycle,frames,footprint,rss,device,windows,layers,drawables,textures,commands")
        log("app")
        guard let gpu = MTLCreateSystemDefaultDevice(), let commands = gpu.makeCommandQueue() else { exit(10) }
        device = gpu
        queue = commands
        log("device")
        open()
        Timer.scheduledTimer(timeInterval: 1.0/30, target: self, selector: #selector(pulse), userInfo: nil, repeats: true)
    }

    // 首窗连续提交120帧，后续每个窗口提交一帧
    private func render() {
        guard let layer, let queue, let window, window.occlusionState.contains(.visible) else { exit(7) }
        let watch = FrameWatch()
        frames.append(watch)
        if mode != "event" { autoreleasepool { ClearPass.draw(layer, queue, watch) } }
        else { ClearPass.draw(layer, queue, watch) }
        last = tick
        log("draw")
    }

    // 在AppKit事件循环中分离提交、空闲、销毁与回落
    @objc private func pulse() {
        if mode == "scope" || mode == "detach" { autoreleasepool { step() } }
        else { step() }
    }

    // 分离每次窗口操作与帧提交的释放作用域
    private func step() {
        // WindowServer确认显示后才推进本轮
        if let window, !window.occlusionState.contains(.visible) {
            waiting += 1
            if waiting >= 90 { log("occluded"); exit(7) }
            return
        }
        waiting = 0
        tick += 1
        if windows.count == 1 && tick <= 120 {
            render()
        } else if window != nil {
            if windows.count > 1 && tick == closeAt + 4 {
                render()
            } else if windows.count == 1 && tick == last + 60 {
                log("idle")
                close()
            } else if windows.count > 1 && tick == last + 3 {
                close()
            }
        } else if windows.count == limit {
            if tick == closeAt + 3 {
                log("closed")
                backdrop?.close()
                backdrop = nil
            }
            if tick == closeAt + 33 { log("after1") }
            if tick == closeAt + 153 {
                log("after5")
                queue = nil
                device = nil
                NSApp.terminate(nil)
            }
        } else if windows.count == 1 && tick == closeAt + 30 {
            log("closed")
            backdrop = blank()
            backdrop?.orderFrontRegardless()
            closeAt = tick + 1
            log("backdrop")
            open()
        } else if windows.count > 1 && tick == closeAt + 3 {
            log("closed")
            open()
        }
    }
}
