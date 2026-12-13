import IwmeiUI

// 离屏检查启动和资源
@MainActor private func checkLaunch(_ window: NSWindow) {
    DispatchQueue.main.async {
        guard !window.isVisible, !NSApp.isActive, NSApp.mainMenu != nil,
              Icons.img(false) != nil, Icons.img(true) != nil else { exit(2) }
        window.close()
        print("StandaloneSettings --smoke OK")
        NSApp.terminate(nil)
    }
}

private let smoke = CommandLine.arguments.contains("--smoke")
let started = Host.run(policy: smoke ? .accessory : .regular, present: smoke ? checkLaunch : nil) {
    Host.wnd(SettingsContent(), title: "项目设置")
}
if !started { exit(1) }
