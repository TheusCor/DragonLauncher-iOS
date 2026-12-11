#import <UIKit/UIKit.h>
@interface DragonXboxDiagram : UIView
@property(nonatomic,copy) void(^choose)(NSInteger code);
@property(nonatomic) BOOL markingsHidden;
@end
