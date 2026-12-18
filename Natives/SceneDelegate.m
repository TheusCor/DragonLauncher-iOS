#import "SceneDelegate.h"
#import "ios_uikit_bridge.h"
#import "utils.h"
#import "input/DragonNativeGamepad.h"
#import <AVFoundation/AVFoundation.h>

extern UIWindow *mainWindow;

// Native local playback, separate from the static iOS launch screen.
@interface DragonIntroView : UIControl
@end
@implementation DragonIntroView
+ (Class)layerClass { return AVPlayerLayer.class; }
@end

static BOOL dragonIntroAttempted = NO;

@interface SceneDelegate ()
@property(nonatomic,strong) DragonNativeGamepad *dragonNativeGamepad;
@property(nonatomic,strong) DragonIntroView *dragonIntroView;
@property(nonatomic,strong) AVPlayer *dragonIntroPlayer;
@property(nonatomic,strong) id dragonIntroEndObserver;
@property(nonatomic,strong) id dragonIntroFailureObserver;
@property(nonatomic,copy) NSString *dragonPreviousAudioCategory;
@property(nonatomic,copy) NSString *dragonPreviousAudioMode;
@property(nonatomic) AVAudioSessionCategoryOptions dragonPreviousAudioOptions;
@property(nonatomic) BOOL dragonChangedAudioCategory;
@property(nonatomic) BOOL dragonSceneActive;
@property(nonatomic) BOOL dragonIntroRevealing;

@end

@implementation SceneDelegate


- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    UIWindowScene *windowScene = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:windowScene];
    self.window.frame = windowScene.coordinateSpace.bounds;
    mainWindow = self.window;
    launchInitialViewController(self.window);
    [self.window makeKeyAndVisible];
    self.dragonNativeGamepad=[[DragonNativeGamepad alloc] initWithWindow:self.window];
}


- (BOOL)dragonIntroCoversHome {
    return self.dragonIntroView!=nil && !self.dragonIntroRevealing;
}

- (BOOL)startDragonIntroIfNeeded {
    if (dragonIntroAttempted) return NO;
    dragonIntroAttempted = YES;
    NSURL *url = [NSBundle.mainBundle URLForResource:@"DragonIntro" withExtension:@"mp4"];
    if (!url) return NO;

    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:url];
    if (!item) return NO;
    AVPlayer *player = [AVPlayer playerWithPlayerItem:item];
    player.actionAtItemEnd = AVPlayerActionAtItemEndPause;
    DragonIntroView *overlay = [[DragonIntroView alloc] initWithFrame:self.window.bounds];
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = UIColor.blackColor;
    overlay.isAccessibilityElement = YES;
    overlay.accessibilityTraits = UIAccessibilityTraitButton;
    overlay.accessibilityLabel = localize(@"dragon.intro.skip", nil);
    [overlay addTarget:self action:@selector(skipDragonIntro) forControlEvents:UIControlEventTouchUpInside];
    AVPlayerLayer *layer = (AVPlayerLayer *)overlay.layer;
    layer.videoGravity = AVLayerVideoGravityResizeAspect;
    layer.player = player;
    self.dragonIntroView = overlay;
    self.dragonIntroPlayer = player;

    // Ambient audio honors the silent switch and mixes with existing audio.
    AVAudioSession *audio = AVAudioSession.sharedInstance;
    self.dragonPreviousAudioCategory = audio.category;
    self.dragonPreviousAudioMode = audio.mode;
    self.dragonPreviousAudioOptions = audio.categoryOptions;
    self.dragonChangedAudioCategory = [audio setCategory:AVAudioSessionCategoryAmbient mode:AVAudioSessionModeDefault options:0 error:NULL];
    if (!self.dragonChangedAudioCategory) player.muted = YES;

    __weak typeof(self) weakSelf = self;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    self.dragonIntroEndObserver = [center addObserverForName:AVPlayerItemDidPlayToEndTimeNotification object:item queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        [weakSelf revealDragonHome];
    }];
    self.dragonIntroFailureObserver = [center addObserverForName:AVPlayerItemFailedToPlayToEndTimeNotification object:item queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        [weakSelf finishDragonIntro];
    }];
    [self.window addSubview:overlay];
    [center postNotificationName:@"DragonIntroVisibilityChanged" object:self.window];
    [player play];
    // Bound startup delay even if the local player stalls or decoding fails.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 7 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [weakSelf finishDragonIntro];
    });
    return YES;
}

- (void)skipDragonIntro { [self revealDragonHome]; }

- (void)revealDragonHome {
    DragonIntroView *overlay = self.dragonIntroView;
    if (!overlay || self.dragonIntroRevealing) return;
    if (!self.dragonSceneActive) { [self finishDragonIntro]; return; }
    self.dragonIntroRevealing = YES;
    [self.dragonIntroPlayer pause];
    BOOL reduced = UIAccessibilityIsReduceMotionEnabled();
    if (!reduced) {
        [NSNotificationCenter.defaultCenter postNotificationName:@"DragonHomeReveal" object:self.window];
    }
    // Retain the final frame through the dissolve. No snapshot of the game.
    [UIView animateWithDuration:reduced ? 0.15 : 0.36 delay:0
        options:UIViewAnimationOptionCurveEaseInOut
        animations:^{ overlay.alpha = 0; }
        completion:^(BOOL finished) {
            if (self.dragonIntroView == overlay) [self finishDragonIntro];
        }];
}

- (void)finishDragonIntro {
    if (!self.dragonIntroView) return;
    [self.dragonIntroPlayer pause];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    if (self.dragonIntroEndObserver) [center removeObserver:self.dragonIntroEndObserver];
    if (self.dragonIntroFailureObserver) [center removeObserver:self.dragonIntroFailureObserver];
    self.dragonIntroEndObserver = nil;
    self.dragonIntroFailureObserver = nil;
    ((AVPlayerLayer *)self.dragonIntroView.layer).player = nil;
    [self.dragonIntroView removeFromSuperview];
    self.dragonIntroRevealing = NO;
    self.dragonIntroView = nil;
    self.dragonIntroPlayer = nil;
    // Also release a waiting landscape on failure or timeout, without replaying the intro.
    if (self.dragonSceneActive) [center postNotificationName:@"DragonIntroVisibilityChanged" object:self.window];
    AVAudioSession *audio = AVAudioSession.sharedInstance;
    if (self.dragonChangedAudioCategory && [audio.category isEqualToString:AVAudioSessionCategoryAmbient] && self.dragonPreviousAudioCategory && self.dragonPreviousAudioMode) {
        [audio setCategory:self.dragonPreviousAudioCategory mode:self.dragonPreviousAudioMode options:self.dragonPreviousAudioOptions error:NULL];
    }
    self.dragonChangedAudioCategory = NO;
    self.dragonPreviousAudioCategory = nil;
    self.dragonPreviousAudioMode = nil;
    if (self.dragonSceneActive) [self.dragonNativeGamepad start];
}

- (void)sceneDidDisconnect:(UIScene *)scene {
    self.dragonSceneActive = NO;
    [self finishDragonIntro];
    [self.dragonNativeGamepad stop];
    // Called as the scene is being released by the system.
    // This occurs shortly after the scene enters the background, or when its session is discarded.
    // Release any resources associated with this scene that can be re-created the next time the scene connects.
    // The scene may re-connect later, as its session was not neccessarily discarded (see `application:didDiscardSceneSessions` instead).
}


- (void)sceneDidBecomeActive:(UIScene *)scene {
    self.dragonSceneActive = YES;
    if (![self startDragonIntroIfNeeded]) [self.dragonNativeGamepad start];
    // Called when the scene has moved from an inactive state to an active state.
    // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
}


- (void)sceneWillResignActive:(UIScene *)scene {
    self.dragonSceneActive = NO;
    [self finishDragonIntro];
    [self.dragonNativeGamepad stop];
    // Called when the scene will move from an active state to an inactive state.
    // This may occur due to temporary interruptions (ex. an incoming phone call).
}


- (void)sceneWillEnterForeground:(UIScene *)scene {
    // Called as the scene transitions from the background to the foreground.
    // Use this method to undo the changes made on entering the background.
}


- (void)sceneDidEnterBackground:(UIScene *)scene {
    // Called as the scene transitions from the foreground to the background.
    // Use this method to save data, release shared resources, and store enough scene-specific state information
    // to restore the scene back to its current state.
    CallbackBridge_pauseGameIfNeed();
}

@end
