#import <UIKit/UIKit.h>
#import "UIKit+hook.h"

#import "customcontrols/ControlLayout.h"
#import "GameSurfaceView.h"
#import "PLLogOutputView.h"

BOOL canAppendToLog;
dispatch_group_t fatalExitGroup;

CGRect virtualMouseFrame;
CGPoint lastVirtualMousePoint;

@interface SurfaceViewController : UIViewController

@property(nonatomic) ControlLayout *ctrlView;
@property(nonatomic) GameSurfaceView* surfaceView;
@property(nonatomic) UIView *touchView;
@property UIImageView* mousePointerView;
@property(nonatomic) UIPanGestureRecognizer* scrollPanGesture;

@property(nonatomic) UIView* rootView;

- (instancetype)initWithMetadata:(NSDictionary *)metadata;
- (void)sendTouchPoint:(CGPoint)location withEvent:(int)event;
- (void)updateSavedResolution;
- (void)updateGrabState;
- (void)dragonCancelFloatingMovement;
- (void)dragonRestoreGamepadCursor;
- (void)dragonToggleGamepadKeyboard;
- (NSString *)dragonReportStatus;
- (void)dragonReportDuration:(NSUInteger)seconds;
- (BOOL)dragonReportActive;
- (void)dragonShareReport;
- (BOOL)dragonReportReady;
- (void)dragonShowReport;
- (void)dragonClickFeedback;
- (NSString *)dragonPerfResultText;
- (void)dragonOpenKeyAssignment;
- (void)dragonSetSlotMode:(BOOL)enabled;
- (void)dragonStepSlotX:(int)x y:(int)y;

+ (GameSurfaceView *)surface;
+ (BOOL)isRunning;

// LogView category
@property(nonatomic) PLLogOutputView* logOutputView;

// Navigation category
@property(nonatomic) NSArray *menuArray;
@property(nonatomic) UITableView *menuView;
@property(nonatomic) UIScreenEdgePanGestureRecognizer* edgeGesture;
@property(nonatomic,strong) UIButton *dragonMenuHandle;
@property(nonatomic,strong) UIControl *dragonMenuShield;
@property(nonatomic) BOOL dragonMenuOpen;
@property(nonatomic) NSInteger dragonPerfPage;
@property(nonatomic,copy) NSArray<NSArray *> *dragonPerfRows;

@end

@interface SurfaceViewController(ExternalDisplay)

- (void)switchToExternalDisplay;
- (void)switchToInternalDisplay;

@end

@interface SurfaceViewController(LogView)
@end

@interface SurfaceViewController(Navigation)<UIGestureRecognizerDelegate, UITableViewDataSource, UITableViewDelegate>

- (void)actionOpenNavigationMenu;
- (void)dragonToggleGamepadMenu;
- (void)dragonOpenQuickGuide;
- (void)dragonRefreshMonitorVisibility;
- (void)dragonRefreshPerformanceVisibility;
- (void)dragonMoveGamepadMenuSelection:(NSInteger)direction;
- (void)dragonActivateGamepadMenuSelection;
- (BOOL)dragonPerfFocused;
- (void)dragonOpenPerfPage:(NSInteger)page;
- (void)dragonRefreshPerfPage;
- (void)dragonPerfBack;
- (void)layoutDragonMenu;
- (void)didSelectMenuItem:(int)item;
- (void)viewWillTransitionToSize_Navigation:(CGRect)frame;

@end
