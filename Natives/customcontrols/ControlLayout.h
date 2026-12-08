#import <UIKit/UIKit.h>

@interface CALayer(private)
@property(atomic, assign) NSUInteger disableUpdateMask;
@end

@interface ControlLayout : UIView

@property(nonatomic) NSMutableDictionary *layoutDictionary;
@property(nonatomic) NSInteger dragonSnapMode;
@property(nonatomic) unsigned dragonSmartMode,dragonSmartMenuMode,dragonSmartGeometryMode;
- (void)dragonApplyGeometryMode:(unsigned)mode;

- (void)loadControlLayout:(NSMutableDictionary *)layoutDictionary;
- (void)loadControlFile:(NSString *)path;
- (void)removeAllButtons;
// Snapshot only actual controls, not temporary UIKit menu/presentation views.
- (NSArray<__kindof UIView *> *)dragonControlButtons;
- (void)hideViewFromCapture:(BOOL)hide;

@end
