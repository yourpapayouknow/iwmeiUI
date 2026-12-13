// 仅在显式指定的屏幕上执行可见测试
import Head

enum TestDisplay {
    // 主屏需单独授权，排除镜像和离线显示器
    static func allowed(_ id: CGDirectDisplayID, main: CGDirectDisplayID,
                        active: Bool, online: Bool, mirrored: Bool, primary: Bool = false) -> Bool {
        id != 0 && main != 0 && (primary ? id == main : id != main) && active && online && !mirrored
    }

    // 通过系统显示器编号定位目标
    @MainActor static func screen(_ id: CGDirectDisplayID, primary: Bool) -> NSScreen? {
        guard let screen = NSScreen.screens.first(where: {
            ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id
        }), allowed(id, main: CGMainDisplayID(), active: CGDisplayIsActive(id) != 0,
                    online: CGDisplayIsOnline(id) != 0, mirrored: CGDisplayIsInMirrorSet(id) != 0, primary: primary)
        else { return nil }
        return screen
    }

    // 将整个窗口含标题栏放入可见区域
    static func origin(_ size: CGSize, in frame: CGRect) -> CGPoint? {
        guard size.width > 0, size.height > 0, size.width <= frame.width, size.height <= frame.height else { return nil }
        return CGPoint(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2)
    }
}
