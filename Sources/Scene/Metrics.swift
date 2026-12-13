// 共享原生测量指标和Metal清屏路径
import Head

// 读取本进程累计CPU秒数及驻留字节
func stats() -> (Double, UInt64) {
    var info = proc_taskinfo()
    let n = Int32(MemoryLayout.size(ofValue: info))
    guard proc_pidinfo(getpid(), PROC_PIDTASKINFO, 0, &info, n) == n else { exit(2) }
    var usage = rusage()
    guard getrusage(RUSAGE_SELF, &usage) == 0 else { exit(3) }
    let cpu = Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec)
        + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec)/1e6
    return (cpu, info.pti_resident_size)
}

// 获取系统计费物理占用
func phys() -> UInt64 {
    var usage = rusage_info_v2()
    let result = withUnsafeMutablePointer(to: &usage) { ptr in
        ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
            proc_pid_rusage(getpid(), RUSAGE_INFO_V2, $0)
        }
    }
    guard result == 0 else { exit(9) }
    return usage.ri_phys_footprint
}

// 仅观察帧对象，不延长其寿命
final class FrameWatch {
    weak var drawable: AnyObject?
    weak var texture: AnyObject?
    weak var command: AnyObject?
}

@MainActor enum ClearPass {
    // 将双缓冲表面绑定到现有视图
    static func attach(_ device: MTLDevice, _ view: NSView) -> CAMetalLayer {
        let layer = CAMetalLayer()
        layer.device = device
        layer.pixelFormat = .bgra8Unorm
        layer.maximumDrawableCount = 2
        layer.framebufferOnly = true
        layer.frame = view.bounds
        layer.drawableSize = view.convertToBacking(view.bounds).size
        view.wantsLayer = true
        view.layer?.addSublayer(layer)
        return layer
    }

    // 提交纯色帧并等待本次GPU工作完成
    static func draw(_ layer: CAMetalLayer, _ commands: MTLCommandQueue, _ watch: FrameWatch? = nil) {
        guard let frame = layer.nextDrawable(), let command = commands.makeCommandBuffer() else { exit(11) }
        watch?.drawable = frame
        watch?.texture = frame.texture
        watch?.command = command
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
}
