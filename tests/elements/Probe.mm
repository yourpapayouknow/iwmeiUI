// 使用Elements现成控件和Quartz后端
#import "Probe.h"
#include <elements.hpp>
#include <memory>

using namespace cycfi::elements;

// 计数后仍执行原版调度
struct Meter : view {
    using view::view;
    NSUInteger ticks = 0;
    void poll() override {
        ++ticks;
        view::poll();
    }
};

@implementation IWProbe {
    std::unique_ptr<Meter> _root;
}

// 读取当前轮询次数
- (NSUInteger)polls {
    return _root->ticks;
}

// 将四种控件交给同一个Elements视图
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _root = std::make_unique<Meter>((__bridge host_view_handle)self);
        auto box = check_box("保留历史");
        box.value(true);
        _root->content(vtile(button("应用"), slide_switch(), box, input_box("项目名称").first));
    }
    return self;
}

// 先解除宿主计时器和视图绑定
- (void)dealloc {
    _root.reset();
}

// 在内存位图验证绘制和输入协议
- (BOOL)verify {
    auto child = self.subviews.firstObject;
    if (self.subviews.count != 1 || child.subviews.count || self.window ||
        ![child conformsToProtocol:@protocol(NSTextInputClient)]) return NO;
    auto space = CGColorSpaceCreateDeviceRGB();
    auto ctx = CGBitmapContextCreate(nullptr, 480, 240, 8, 480*4, space, kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!ctx) return NO;
    {
        cycfi::artist::canvas canvas{reinterpret_cast<cycfi::artist::canvas_impl*>(ctx)};
        _root->draw(canvas);
    }
    auto data = static_cast<unsigned char*>(CGBitmapContextGetData(ctx));
    int pixels = 0;
    for (int i = 0; i < 480*240; ++i) pixels += data[4*i+3] != 0;
    CGContextRelease(ctx);
    return pixels > 0 && pixels < 480*240;
}
@end
