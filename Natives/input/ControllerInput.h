#import <GameController/GameController.h>
#import <UIKit/UIKit.h>

@interface ControllerInput : NSObject

+ (void)initKeycodeTable;
+ (NSArray *)dragonMappingForGameplay:(BOOL)gameplay;
+ (BOOL)dragonLayersEnabled;
+ (NSString *)dragonLoadedMapName;
// 0 normal, 1 LB, 2 RB, 3 both, 4 Java menus. Read-only runtime snapshot.
+ (NSDictionary *)dragonGuideBindingForButton:(NSInteger)button page:(NSInteger)page;
+ (BOOL)dragonTrainingMode;
+ (void)dragonSetTrainingMode:(BOOL)enabled;
+ (void)registerControllerCallbacks:(GCController *)controller;
+ (void)unregisterControllerCallbacks:(GCController *)controller;
+ (void)tick;
+ (void)reset;
+ (BOOL)isShiftHeld;
+ (void)reloadMenuPreferences;
+ (void)setGameSurfaceVisible:(BOOL)visible;
+ (void)suspendHomeCapture;
+ (GCController *)activeControllerForMonitoring;

@end
