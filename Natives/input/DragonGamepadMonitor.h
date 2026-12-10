#import <UIKit/UIKit.h>
#import <GameController/GameController.h>
@interface DragonGamepadMonitor : UIView
- (void)layoutInBounds:(CGRect)bounds safeInsets:(UIEdgeInsets)insets corner:(NSString *)corner sizePercent:(NSInteger)size opacityPercent:(NSInteger)opacity;
- (void)updateController:(GCController *)controller;
@end
