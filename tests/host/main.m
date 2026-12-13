// 独立测量不链接项目Swift模块的AppKit宿主
#import <AppKit/AppKit.h>
#import <libproc.h>

// 采集与Swift端同口径的物理占用
static void mark(const char *stage) {
    struct rusage_info_v2 info = {0};
    if (proc_pid_rusage(getpid(), RUSAGE_INFO_V2, (rusage_info_t *)&info)) exit(9);
    printf("%s,%llu\n", stage, info.ri_phys_footprint);
}

@interface Host : NSObject<NSApplicationDelegate>
@property(strong) NSWindow *window;
@property NSInteger tick;
@end

@implementation Host
// 复用相同命令和编辑快捷键
- (void)menu {
    NSMenu *bar = [NSMenu new];
    for (NSArray *group in @[@[@"应用", @[@"退出", @"terminate:", @"q"]],
                             @[@"编辑", @[@"撤销", @"undo:", @"z"], @[@"剪切", @"cut:", @"x"],
                               @[@"复制", @"copy:", @"c"], @[@"粘贴", @"paste:", @"v"], @[@"全选", @"selectAll:", @"a"]]]) {
        NSMenu *sub = [[NSMenu alloc] initWithTitle:group.firstObject];
        [bar addItemWithTitle:group.firstObject action:nil keyEquivalent:@""].submenu = sub;
        for (NSUInteger i = 1; i < group.count; ++i) {
            NSArray *item = group[i];
            [sub addItemWithTitle:item[0] action:NSSelectorFromString(item[1]) keyEquivalent:item[2]];
        }
    }
    NSApp.mainMenu = bar;
}

// 按相同尺寸、磨砂、标题栏和窗口层级构造空壳
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    mark("launched");
    [self menu];
    mark("menu");
    NSRect rect = NSMakeRect(0, 0, 1080, 620);
    NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
        NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;
    _window = [[NSWindow alloc] initWithContentRect:rect styleMask:style backing:NSBackingStoreBuffered defer:NO];
    _window.releasedWhenClosed = NO;
    _window.title = @"iwmeiUI";
    _window.contentMinSize = NSMakeSize(760, 480);
    if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency) exit(17);
    NSVisualEffectView *effect = [[NSVisualEffectView alloc] initWithFrame:rect];
    effect.material = NSVisualEffectMaterialSidebar;
    effect.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    effect.state = NSVisualEffectStateActive;
    _window.contentView = effect;
    [effect addSubview:[[NSView alloc] initWithFrame:rect]];
    [_window center];
    mark("window");
    _window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    _window.opaque = NO;
    _window.backgroundColor = NSColor.clearColor;
    mark("theme");
    _window.level = NSFloatingWindowLevel;
    [_window orderFrontRegardless];
    mark("ordered");
    [NSTimer scheduledTimerWithTimeInterval:1.0/30 target:self selector:@selector(pulse:) userInfo:nil repeats:YES];
}

// 记录显示一秒与两秒的读数
- (void)pulse:(NSTimer *)timer {
    ++_tick;
    if (_tick < 30) return;
    if (!(_window.occlusionState & NSWindowOcclusionStateVisible)) exit(7);
    if (_tick == 30) mark("visible");
    if (_tick == 60) {
        mark("idle");
        [NSApp terminate:nil];
    }
}
@end

// 只接受显式主屏测试
int main(void) {
    @autoreleasepool {
        const char *target = getenv("IWMEI_TEST_DISPLAY");
        if (!target || strcmp(target, "main") != 0) return 16;
        mark("entry");
        NSApplication *app = NSApplication.sharedApplication;
        mark("application");
        if (CGDisplayIsInMirrorSet(CGMainDisplayID()) || ![app setActivationPolicy:NSApplicationActivationPolicyAccessory]) return 16;
        mark("activation");
        Host *host __attribute__((objc_precise_lifetime)) = [Host new];
        app.delegate = host;
        [app run];
    }
    return 0;
}
