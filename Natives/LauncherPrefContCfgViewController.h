#import <UIKit/UIKit.h>

@interface LauncherPrefContCfgViewController : UITableViewController
- (void)dragonGamepadBack;
- (UIViewController *)dragonPickerForButton:(NSNumber *)button page:(NSInteger)page changed:(void(^)(void))changed;
- (BOOL)dragonSaveDraft;
@property(nonatomic) BOOL dragonOfferPresetOnAppear;
@property(nonatomic) BOOL dragonInGameStudio,dragonOpenedInGameplay;

@end

