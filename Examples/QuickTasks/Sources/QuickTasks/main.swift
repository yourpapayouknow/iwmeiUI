import IwmeiUI

private func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("QuickTasks：\(message)\n".utf8))
    exit(1)
}

private let args = CommandLine.arguments.dropFirst()
private let smoke = args.elementsEqual(["--smoke"])
guard args.isEmpty || smoke else { fail("用法：QuickTasks [--smoke]") }

private let file: URL
if smoke {
    file = FileManager.default.temporaryDirectory.appending(path: "QuickTasks-\(UUID())/tasks.json")
} else {
    do { file = try TaskStore.defaultFileURL() }
    catch { fail("无法定位应用数据目录，请检查访问权限。\(error.localizedDescription)") }
}

private let store: TaskStore
do { store = try TaskStore(fileURL: file) }
catch { fail("无法读取任务：\(error.localizedDescription)\n请检查权限或从备份恢复 \(file.path)。") }

// 仅清理由本次检查独占创建的目录
@MainActor private func checkStore() throws {
    let files = FileManager.default
    let directory = file.deletingLastPathComponent()
    try files.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? files.removeItem(at: directory) }
    let item = try store.add("离屏读写检查")
    guard try TaskStore(fileURL: file).items == [item] else { throw TaskStore.Failure.invalidData }
}

@MainActor private func checkLaunch(_ window: NSWindow) {
    DispatchQueue.main.async {
        window.contentView?.layoutSubtreeIfNeeded()
        guard smoke, !window.isVisible, !NSApp.isActive, NSApp.mainMenu != nil,
              window.toolbar?.items.isEmpty == false, let input = window.initialFirstResponder,
              input.window === window, input.identifier?.rawValue == "taskInput", !input.bounds.isEmpty
        else {
            window.close()
            fail("离屏启动检查失败。")
        }
        do { try checkStore() }
        catch {
            window.close()
            fail("临时任务读写检查失败：\(error.localizedDescription)")
        }
        window.close()
        print("QuickTasks --smoke OK")
        NSApp.terminate(nil)
    }
}

let started = Host.run(policy: smoke ? .accessory : .regular, present: smoke ? checkLaunch : nil) {
    TaskInboxView(store: store).makeWindow()
}
if !started { fail("无法启动独立窗口，请检查是否已有应用接管主循环。") }
