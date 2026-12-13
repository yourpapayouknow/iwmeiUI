// 统一窗口内的品牌色

public enum Theme: Sendable, CaseIterable {
    case dark, light

    public static let fieldRadius: CGFloat = 8
    public static let cardRadius: CGFloat = 12
    public static let pillRadius: CGFloat = 18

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
    public var rim: NSColor { rgb(0x685950, 0xFBF8F5) }
    public var text: NSColor { rgb(0xF5F7FA, 0x102F40) }
    public var muted: NSColor { rgb(0xA8A29E, 0x4A6B79) }
    public var primary: NSColor { rgb(0xFB923C, 0xFF925B) }
    public var hover: NSColor { rgb(0xFDBA74, 0xFFE2D2) }
    public var accent: NSColor { rgb(0xFB923C, 0xA94F27) }
    public var edge: NSColor { rgb(0xC2410C, 0xA94F27) }
    public var tint: NSColor { rgb(0x431D0D, 0xFFE2D2) }
    public var primaryInk: NSColor { self == .dark ? canvas : text }
    public var focus: NSColor { self == .dark ? hover : accent }

    // 侧栏和内容区各着色一次
    public var wash: NSColor { canvas.withAlphaComponent(self == .dark ? 0.36 : 0.28) }
    public var panel: NSColor { pane.withAlphaComponent(self == .dark ? 0.44 : 0.32) }
    public var frost: NSColor { card.withAlphaComponent(self == .dark ? 0.50 : 0.44) }
    public var inset: NSColor { field.withAlphaComponent(self == .dark ? 0.48 : 0.38) }
    public var selection: NSColor {
        self == .dark ? primary.withAlphaComponent(0.20) : tint.withAlphaComponent(0.80)
    }
    public var secondary: NSColor { card.withAlphaComponent(self == .dark ? 0.60 : 0.54) }
    public var notice: NSColor { tint.withAlphaComponent(self == .dark ? 0.82 : 0.76) }
    public var outline: NSColor { line.withAlphaComponent(self == .dark ? 0.68 : 0.60) }
    public var shade: NSColor { self == .dark ? canvas : text }
    public var far: Double { self == .dark ? 0.08 : 0.035 }
    public var near: Double { self == .dark ? 0.14 : 0.07 }
    public var lip: NSColor { rim.withAlphaComponent(self == .dark ? 0.38 : 0.42) }

    // 仅在系统允许透明时透出窗口后方材质
    @MainActor public func bckdrp(_ window: NSWindow) {
        let glass = (window.contentView as? Backdrop)?.effect != nil ||
            (window.contentView is NSVisualEffectView && !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency)
        window.isOpaque = !glass
        window.backgroundColor = glass ? .clear : canvas
    }
}
