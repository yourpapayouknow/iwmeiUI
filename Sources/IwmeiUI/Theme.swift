// 统一窗口内的品牌色
@_exported import Head

public enum Theme: Sendable, CaseIterable {
    case dark, light

    // 从双主题色值生成标准颜色
    private func rgb(_ d: Int, _ l: Int) -> NSColor {
        let v = self == .dark ? d : l
        return NSColor(srgbRed: CGFloat(v >> 16)/255, green: CGFloat(v >> 8 & 255)/255,
                       blue: CGFloat(v & 255)/255, alpha: 1)
    }

    public var canvas: NSColor { rgb(0x141313, 0xF1EBE5) }
    public var pane: NSColor { rgb(0x242120, 0xF1EBE5) }
    public var card: NSColor { rgb(0x2E2925, 0xFBF8F5) }
    public var field: NSColor { rgb(0x171514, 0xF1EBE5) }
    public var line: NSColor { rgb(0x3B332E, 0xD8CDC4) }
    public var rim: NSColor { rgb(0x685950, 0xFFFFFF) }
    public var text: NSColor { rgb(0xF5F7FA, 0x102F40) }
    public var muted: NSColor { rgb(0xA8A29E, 0x4A6B79) }
    public var primary: NSColor { rgb(0xFB923C, 0xFF925B) }
    public var hover: NSColor { rgb(0xFDBA74, 0xA94F27) }
    public var accent: NSColor { rgb(0xFB923C, 0xA94F27) }
    public var edge: NSColor { rgb(0xC2410C, 0xA94F27) }
    public var tint: NSColor { rgb(0x431D0D, 0xFFE2D2) }
}
