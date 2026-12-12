// 用独立进程检查Swift桥接和静默轮询开销
import Scene
import ElementsProbe

@MainActor final class Trial: Sample {
    let root: NSView = IWProbe(frame: NSRect(x: 0, y: 0, width: 480, height: 240))

    // 沿用现有窗口主题
    func apply(_ model: Model) {
        guard let window = root.window else { return }
        window.appearance = NSAppearance(named: .darkAqua)
        Theme.dark.bckdrp(window)
    }
}

// 测量未显示视图的主线程运行循环
@MainActor func idle(_ active: Bool) {
    let app = NSApplication.shared
    guard app.setActivationPolicy(.accessory), !app.isActive else { exit(2) }
    let rect = NSRect(x: 0, y: 0, width: 480, height: 240)
    let view: NSView = active ? IWProbe(frame: rect) : NSView(frame: rect)
    if active && (view as? IWProbe)?.verify() != true { exit(3) }
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.25))
    let before = (view as? IWProbe)?.polls ?? 0
    let wall = ProcessInfo.processInfo.systemUptime
    let start = clock()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 2))
    let cpu = Double(clock() - start) / Double(CLOCKS_PER_SEC)
    let elapsed = ProcessInfo.processInfo.systemUptime - wall
    let count = ((view as? IWProbe)?.polls ?? 0) - before
    guard view.window == nil, !app.isActive, elapsed >= 1.95 else { exit(4) }
    print(cpu, elapsed, count, separator: ",")
}

switch CommandLine.arguments.dropFirst().first {
case "elements": idle(true)
case "empty": idle(false)
case "inspect": Runner.inspect { Trial() }
default: exit(1)
}
