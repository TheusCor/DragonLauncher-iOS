#import <GameController/GameController.h>
#import <UIKit/UIKit.h>

@interface ControllerInput : NSObject

+ (void)initKeycodeTable;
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
