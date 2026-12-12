// 为Swift暴露单个AppKit容器
#import <AppKit/AppKit.h>

@interface IWProbe : NSView
@property(nonatomic, readonly) NSUInteger polls;
- (BOOL)verify;
@end
