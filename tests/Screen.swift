// 验证屏幕筛选与放置边界，不创建窗口
@testable import Scene
import Testing

@Test func screens() {
    #expect(TestDisplay.allowed(1, main: 1, active: true, online: true, mirrored: false, primary: true))
    #expect(!TestDisplay.allowed(1, main: 2, active: true, online: true, mirrored: false, primary: true))
    #expect(!TestDisplay.allowed(1, main: 1, active: true, online: true, mirrored: true, primary: true))
    #expect(TestDisplay.allowed(2, main: 1, active: true, online: true, mirrored: false))
    #expect(!TestDisplay.allowed(1, main: 1, active: true, online: true, mirrored: false))
    #expect(!TestDisplay.allowed(0, main: 1, active: true, online: true, mirrored: false))
    #expect(!TestDisplay.allowed(2, main: 0, active: true, online: true, mirrored: false))
    #expect(!TestDisplay.allowed(2, main: 1, active: false, online: true, mirrored: false))
    #expect(!TestDisplay.allowed(2, main: 1, active: true, online: false, mirrored: false))
    #expect(!TestDisplay.allowed(2, main: 1, active: true, online: true, mirrored: true))
}

// 副屏可在主屏左侧或下方
@Test func placement() {
    let frame = CGRect(x: -1440, y: -900, width: 1440, height: 850)
    #expect(TestDisplay.origin(frame.size, in: frame) == frame.origin)
    #expect(TestDisplay.origin(CGSize(width: 1080, height: 650), in: frame) == CGPoint(x: -1260, y: -800))
    #expect(TestDisplay.origin(CGSize(width: 1080, height: 851), in: frame) == nil)
    #expect(TestDisplay.origin(CGSize(width: 1441, height: 620), in: frame) == nil)
    #expect(TestDisplay.origin(.zero, in: frame) == nil)
}
