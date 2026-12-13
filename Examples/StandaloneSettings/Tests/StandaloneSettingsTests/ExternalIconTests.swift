import IwmeiUI
import Testing

extension StandaloneSettingsTests {
    // 在固定倍率下离屏绘制导航行
    private func drawRow(_ button: Button, theme: Theme) throws -> NSBitmapImageRep {
        button.frame = CGRect(x: 0, y: 0, width: 208, height: 36)
        button.appearance = NSAppearance(named: theme == .light ? .aqua : .darkAqua)
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 208, pixelsHigh: 36,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0))
        let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        NSColor.clear.setFill()
        button.bounds.fill(using: .copy)
        button.draw(button.bounds)
        return bitmap
    }

    // 内置和应用自带的模板图均跟随选中状态着色
    @Test(arguments: Theme.allCases) func navigationIcons(theme: Theme) throws {
        _ = NSApplication.shared
        let url = try #require(Bundle.module.url(forResource: "client-project", withExtension: "svg"))
        let image = try #require(NSImage(contentsOf: url))
        image.isTemplate = true
        for button in [UI.navbtn("项目", image), UI.navsvg("常规", settings: false),
                       UI.navsvg("偏好", settings: true)] {
            #expect(button.image?.isValid == true)
            #expect(button.accessibilityLabel() == button.title)
            for selected in [false, true] {
                UI.navsel(button, selected)
                let row = try drawRow(button, theme: theme)
                let ink = selected ? theme.accent : theme.muted
                let matches = (14..<32).contains { x in
                    guard let pixel = row.colorAt(x: x, y: 18)?.usingColorSpace(.sRGB) else { return false }
                    return pixel.alphaComponent > 0.95 && abs(pixel.redComponent - ink.redComponent) < 0.05
                        && abs(pixel.greenComponent - ink.greenComponent) < 0.05
                        && abs(pixel.blueComponent - ink.blueComponent) < 0.05
                }
                #expect(matches, "导航图标：\(button.title)，选中：\(selected)")
            }
        }
    }

    @Test func missingIcon() throws {
        _ = NSApplication.shared
        let url = Bundle.module.url(forResource: "absent", withExtension: "svg")
        let button = UI.navbtn("项目", url.flatMap { NSImage(contentsOf: $0) })
        #expect(button.image == nil && button.accessibilityLabel() == "项目")
        let row = try drawRow(button, theme: .light)
        let hasTitle = (42..<100).contains { x in
            (8..<28).contains { y in (row.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
        }
        #expect(hasTitle)
        UI.navsel(button, true)
        #expect(button.state == .on)
    }
}
