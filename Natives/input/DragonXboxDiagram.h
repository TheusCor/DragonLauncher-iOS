#import <UIKit/UIKit.h>
@interface DragonXboxDiagram : UIView
@property(nonatomic,copy) void(^choose)(NSInteger code);
@property(nonatomic) BOOL markingsHidden;
// Optional read-only guide presentation; nil leaves Studio artwork unchanged.
@property(nonatomic,copy) NSNumber *guideSelectedButton;
@property(nonatomic,copy) NSSet<NSNumber *> *guideHighlightedButtons;
@property(nonatomic,copy) NSDictionary<NSNumber *,NSString *> *guideActionLabels;
@end
