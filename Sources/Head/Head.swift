// 集中导出系统窗口与绘图接口
@_exported import AppKit

// 缓存两端共用的导航模板图
@MainActor public enum Icons {
    private static let images = ["home_1", "settings_1"].map { name -> NSImage? in
        guard let url = Bundle.module.url(forResource: name, withExtension: "svg"),
              let image = NSImage(contentsOf: url) else { return nil }
        image.isTemplate = true
        return image
    }
    // 按分类读取图标
    public static func img(_ settings: Bool) -> NSImage? { images[settings ? 1 : 0] }
}

// 设备与交换表面接口
@_exported import Metal
@_exported import QuartzCore
