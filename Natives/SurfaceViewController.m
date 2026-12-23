#import <AVFoundation/AVFoundation.h>
#import "input/DragonSelectionDot.h"
#import <GameController/GameController.h>
#import <objc/runtime.h>
#include <mach/mach.h>
#import "DragonProfiler.h"
#import "DragonGuide.h"
#include <stdint.h>
#include <stdbool.h>
extern void DragonSetFrameCap(int cap);
extern uint64_t DragonTakePacedNs(void);
extern void DragonPerformanceSetCounting(bool enabled);
extern uint64_t DragonPerformanceSwapCount(void);

#import "authenticator/BaseAuthenticator.h"
#import "customcontrols/ControlButton.h"
#import "customcontrols/DragonSmartHUD.h"
#import "customcontrols/ControlDrawer.h"
#import "customcontrols/ControlJoystick.h"
#import "customcontrols/ControlSubButton.h"
#import "customcontrols/CustomControlsUtils.h"

#import "input/ControllerInput.h"
#import "input/DragonGamepad.h"
#import "input/DragonModBindings.h"
#import "input/DragonGamepadMonitor.h"
#import "input/GyroInput.h"
#import "input/KeyboardInput.h"

#import "JavaLauncher.h"
#import "LauncherPreferences.h"
#import "MinecraftResourceUtils.h"
#import "PLProfiles.h"
#import "SurfaceViewController.h"
#import "TrackedTextField.h"
#import "UIKit+hook.h"
#import "ios_uikit_bridge.h"

#include "glfw_keycodes.h"
#include "input/DragonMovement.h"
#include "utils.h"

#include <dlfcn.h>

int memorystatus_control(uint32_t command, int32_t pid, uint32_t flags, void *buffer, size_t buffersize);
#define MEMORYSTATUS_CMD_SET_JETSAM_TASK_LIMIT        6

static int currentHotbarSlot = -1;
static GameSurfaceView* pojavWindow;

// Independent touch-only overlay, below the existing HUD and above the game
// surface. It never participates in control-map serialization or camera gestures.
@interface DragonFloatingStick : UIView {
    DragonSprintState _sprint;
    DragonTapState _taps;
    DragonTapSequence _tapSequence;
}
@property(nonatomic,strong) NSArray<UIView *> *trail;
@property(nonatomic) CGPoint recentOrigin, touchStart;
@property(nonatomic) NSTimeInterval touchStartedAt;
@property(nonatomic) CGFloat touchExcursion;
@property(nonatomic) BOOL touchMovedDirection, tapSprint;
@property(nonatomic) NSUInteger tapGeneration;
@property(nonatomic) BOOL sprintEnabled, minimalStyle, sprintKeyDown;
@property(nonatomic, copy) BOOL (^canStart)(void);
@property(nonatomic, strong) UIView *ring, *knob;
@property(nonatomic, strong) UITouch *activeTouch;
@property(nonatomic) CGPoint origin;
@property(nonatomic) uint8_t pressedMask;
@property(nonatomic) CGFloat diameter, opacity, sensitivity, deadzone;
- (void)cancelMovement;
- (void)reloadPreferences;
@end

@implementation DragonFloatingStick
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.multipleTouchEnabled = YES;
        self.clipsToBounds = NO;
        self.accessibilityElementsHidden = YES;
        self.ring = [UIView new];
        self.ring.userInteractionEnabled = NO;
        self.ring.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.52];
        self.ring.layer.borderWidth = 1.5;
        self.ring.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.75].CGColor;
        self.knob = [UIView new];
        self.knob.userInteractionEnabled = NO;
        self.knob.backgroundColor = [UIColor colorWithWhite:0.85 alpha:0.82];
        self.knob.layer.borderColor = [UIColor colorWithWhite:.18 alpha:.8].CGColor;
        self.knob.layer.borderWidth = 1;
        [self addSubview:self.ring];
        NSMutableArray *dots=[NSMutableArray new];
        for (NSInteger i=0;i<6;i++) {
            UIView *dot=[UIView new];
            dot.userInteractionEnabled=NO;
            dot.backgroundColor=[UIColor colorWithWhite:1 alpha:.9];
            dot.hidden=YES;
            [self addSubview:dot];
            [dots addObject:dot];
        }
        self.trail=dots.copy;
        [self addSubview:self.knob];
        self.ring.hidden = self.knob.hidden = YES;
        [self reloadPreferences];
    }
    return self;
}
- (void)reloadPreferences {
    [self cancelMovement];
    self.diameter = MAX(64, MIN(160, getPrefFloat(@"control.dragon_joystick_size")));
    self.opacity = MAX(0.15, MIN(1, getPrefFloat(@"control.dragon_joystick_opacity") / 100.0));
    self.sensitivity = MAX(0.5, MIN(2, getPrefFloat(@"control.dragon_joystick_sensitivity") / 100.0));
    self.deadzone = MAX(0.10, MIN(0.50, getPrefFloat(@"control.dragon_joystick_deadzone") / 100.0));
    self.sprintEnabled=getPrefBool(@"control.dragon_joystick_sprint");
    self.minimalStyle=getPrefBool(@"control.dragon_joystick_minimal");
    self.ring.alpha = self.knob.alpha = self.opacity;
    self.ring.bounds = CGRectMake(0, 0, self.diameter, self.diameter);
    self.ring.layer.cornerRadius = self.diameter / 2;
    CGFloat knobSize = self.diameter * (self.minimalStyle ? .29 : .36);
    for (NSUInteger i=0;i<self.trail.count;i++) {
        UIView *dot=self.trail[i];
        CGFloat size=knobSize*(.18+.075*i);
        dot.bounds=CGRectMake(0,0,size,size);
        dot.layer.cornerRadius=size/2;
    }
    self.knob.bounds = CGRectMake(0, 0, knobSize, knobSize);
    self.knob.layer.cornerRadius = knobSize / 2;
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || !self.userInteractionEnabled || self.activeTouch ||
        !self.canStart || !self.canStart()) return nil;
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    // Leave the upper HUD, right camera region and central hotbar available.
    if (point.x >= 0 && point.x < w * 0.45 &&
        point.y >= h * 0.25 && point.y < h * 0.88) return self;
    return nil;
}
- (void)sendMask:(uint8_t)mask {
    const int keys[] = {GLFW_KEY_W, GLFW_KEY_A, GLFW_KEY_S, GLFW_KEY_D};
    const uint8_t changed = self.pressedMask ^ mask;
    // Release old directions before pressing the new ones, and only emit deltas.
    for (int i=0;i<4;i++) if ((changed & (1<<i)) && !(mask & (1<<i)))
        CallbackBridge_nativeSendKey(keys[i], 0, 0, 0);
    for (int i=0;i<4;i++) if ((changed & (1<<i)) && (mask & (1<<i)))
        CallbackBridge_nativeSendKey(keys[i], 0, 1, 0);
    self.pressedMask = mask;
}
- (void)setSprintActive:(BOOL)active {
    if (self.sprintKeyDown==active) return;
    CallbackBridge_nativeSendKey(GLFW_KEY_LEFT_CONTROL,0,active?1:0,0);
    self.sprintKeyDown=active;
}
- (void)hideStick {
    [self.knob.layer removeAllAnimations];
    self.ring.hidden=self.knob.hidden=YES;
    for (UIView *dot in self.trail) dot.hidden=YES;
}
- (void)stopTapSequence {
    self.tapGeneration++;
    if (_tapSequence.phase!=DragonTapIdle) {
        DragonTapSequenceReset(&_tapSequence);
        [self setSprintActive:NO];
        [self sendMask:0];
    }
}
- (void)emitMask:(uint8_t)mask sprint:(BOOL)sprint {
    if (DragonTapSequenceDefer(&_tapSequence,mask,sprint)) return;
    if (!sprint) [self setSprintActive:NO];
    [self sendMask:mask];
    if (sprint) [self setSprintActive:YES];
}
- (void)beginTapPulse {
    [self stopTapSequence];
    DragonTapSequenceBegin(&_tapSequence);
    [self setSprintActive:NO];
    [self sendMask:DragonW];
    NSUInteger generation=self.tapGeneration;
    __weak DragonFloatingStick *weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(DRAGON_TAP_PULSE_SECONDS*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        DragonFloatingStick *owner=weakSelf;
        if (!owner || owner.tapGeneration!=generation) return;
        if (!owner.canStart || !owner.canStart()) { [owner cancelMovement]; return; }
        [owner sendMask:0];
        DragonTapSequenceRelease(&owner->_tapSequence);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(DRAGON_TAP_GAP_SECONDS*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            DragonFloatingStick *current=weakSelf;
            if (!current || current.tapGeneration!=generation) return;
            if (!current.canStart || !current.canStart()) { [current cancelMovement]; return; }
            int sprint=0;
            uint8_t mask=DragonTapSequenceResume(&current->_tapSequence,&sprint);
            if (current.activeTouch) [current emitMask:mask sprint:sprint];
        });
    });
}
- (void)cancelMovement {
    [self stopTapSequence];
    [self setSprintActive:NO];
    [self sendMask:0];
    DragonSprintReset(&_sprint);
    DragonTapReset(&_taps);
    self.tapSprint=NO;
    self.activeTouch=nil;
    [self hideStick];
}
- (void)moveAt:(CGPoint)point time:(NSTimeInterval)now {
    CGFloat travel=self.diameter*.32/self.sensitivity;
    CGFloat dx=point.x-self.origin.x,dy=point.y-self.origin.y;
    CGFloat distance=hypot(dx,dy);
    uint8_t mask=DragonMovementMask(dx,dy,travel,self.deadzone);
    if (mask) self.touchMovedDirection=YES;
    BOOL sprint=DragonSprintUpdate(&_sprint,mask,now,self.sprintEnabled);
    [self emitMask:mask sprint:sprint];
    if (distance>travel) {
        self.origin=CGPointMake(point.x-dx*travel/distance,point.y-dy*travel/distance);
        dx=point.x-self.origin.x; dy=point.y-self.origin.y; distance=travel;
    }
    CGFloat visualTravel=self.diameter*.32;
    CGFloat scale=distance>0 ? visualTravel*MIN(1,distance/travel)/distance : 0;
    self.ring.hidden=self.minimalStyle;
    self.ring.center=self.origin;
    self.knob.hidden=NO;
    self.knob.center=self.minimalStyle ? point : CGPointMake(self.origin.x+dx*scale,self.origin.y+dy*scale);
    self.knob.backgroundColor=sprint ? [UIColor colorWithRed:1 green:.79 blue:.43 alpha:.94] : [UIColor colorWithWhite:.85 alpha:.82];
    for (NSUInteger i=0;i<self.trail.count;i++) {
        UIView *dot=self.trail[i];
        CGFloat f=(i+1.0)/(self.trail.count+1.0);
        dot.hidden=!self.minimalStyle || distance<travel*self.deadzone;
        dot.center=CGPointMake(self.origin.x+dx*f,self.origin.y+dy*f);
        dot.alpha=self.opacity*(.12+.3*f);
    }
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.activeTouch || !self.canStart || !self.canStart()) return;
    for (UITouch *touch in touches) {
        if (touch.type != UITouchTypeDirect) continue;
        self.activeTouch = touch;
        CGPoint point=[touch locationInView:self];
        CGFloat travel=self.diameter*.32/self.sensitivity;
        CGFloat dx=point.x-self.recentOrigin.x,dy=point.y-self.recentOrigin.y;
        BOOL armed=DragonSprintArmed(&_sprint,touch.timestamp);
        BOOL retap=self.sprintEnabled && DragonSprintRetap(&_sprint,dx,dy,travel,self.deadzone,touch.timestamp);
        BOOL doubleTap=DragonTapConsume(&_taps,point.x,point.y,travel,touch.timestamp,self.sprintEnabled);
        if (!doubleTap) [self stopTapSequence];
        self.touchStart=point;
        self.touchStartedAt=touch.timestamp;
        self.touchExcursion=0;
        self.touchMovedDirection=NO;
        self.tapSprint=doubleTap;
        if (doubleTap) {
            // Give the second held tap a virtual forward displacement.
            // A real drag can still steer or return to neutral afterwards.
            self.origin=CGPointMake(point.x,point.y+travel);
            DragonSprintStartTap(&_sprint,touch.timestamp);
        } else {
            if (!retap && (!armed || hypot(dx,dy)>travel*2.2)) DragonSprintReset(&_sprint);
            self.origin=retap ? self.recentOrigin : point;
        }
        self.knob.alpha=self.opacity;
        [self moveAt:point time:touch.timestamp];
        if (!UIAccessibilityIsReduceMotionEnabled()) {
            self.knob.alpha=0;
            [UIView animateWithDuration:.09 delay:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction animations:^{ self.knob.alpha=self.opacity; } completion:nil];
        }
        break;
    }
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!self.activeTouch || ![touches containsObject:self.activeTouch]) return;
    if (!self.canStart || !self.canStart()) { [self cancelMovement]; return; }
    CGPoint point=[self.activeTouch locationInView:self];
    self.touchExcursion=MAX(self.touchExcursion,hypot(point.x-self.touchStart.x,point.y-self.touchStart.y));
    [self moveAt:point time:self.activeTouch.timestamp];
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!self.activeTouch || ![touches containsObject:self.activeTouch]) return;
    if (!self.canStart || !self.canStart()) { [self cancelMovement]; return; }
    self.recentOrigin=self.origin;
    CGPoint end=[self.activeTouch locationInView:self];
    CGFloat excursion=MAX(self.touchExcursion,hypot(end.x-self.touchStart.x,end.y-self.touchStart.y));
    DragonTapFinish(&_taps,self.touchStart.x,self.touchStart.y,
        self.activeTouch.timestamp-self.touchStartedAt,excursion,self.activeTouch.timestamp,
        self.sprintEnabled && !self.touchMovedDirection && !self.tapSprint);
    self.tapSprint=NO;
    DragonSprintUpdate(&_sprint,0,self.activeTouch.timestamp,self.sprintEnabled);
    [self stopTapSequence];
    [self setSprintActive:NO];
    [self sendMask:0];
    self.activeTouch=nil;
    [self hideStick];
    if (_taps.armed) [self beginTapPulse];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.activeTouch && [touches containsObject:self.activeTouch]) [self cancelMovement];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) [self cancelMovement];
}
@end

static BOOL DragonIsMovementKey(int key) {
    return key == GLFW_KEY_W || key == GLFW_KEY_A || key == GLFW_KEY_S || key == GLFW_KEY_D;
}
static BOOL DragonIsSimpleMovementButton(ControlButton *button) {
    if ([button isKindOfClass:ControlJoystick.class]) return YES;
    // Do not hide drawers or combined mod commands.
    if (button.class != ControlButton.class) return NO;
    BOOL found = NO;
    for (NSNumber *key in button.properties[@"keycodes"]) {
        if (key.intValue == 0) continue;
        if (!DragonIsMovementKey(key.intValue)) return NO;
        found = YES;
    }
    return found;
}

// Gamepad-only keyboard; never activates the iOS input accessory or resizes Java.
extern bool isUseStackQueueCall;
@interface DragonGamepadKeyboardController : UIViewController
@property(nonatomic,strong) UIView *panel;
@property(nonatomic,strong) UIStackView *rows;
@property(nonatomic) BOOL upper;
@property(nonatomic) NSInteger keyPage;
@property(nonatomic) BOOL assignmentOpen;
@property(nonatomic) BOOL legacyAssignment;
@property(nonatomic) NSInteger assignmentPage,assignmentModifier;
@property(nonatomic) BOOL commandsOpen;
@property(nonatomic) NSInteger editingFavorite;
@property(nonatomic,strong) NSMutableArray<NSString *> *favorites;
@property(nonatomic,strong) NSMutableString *favoriteDraft;
@property(nonatomic,copy) NSString *favoritesKey;
@property(nonatomic,strong) UILabel *commandHint;
@property(nonatomic,strong) NSMutableString *typed;
@property(nonatomic,strong) UIButton *sendKey;
@property(nonatomic) BOOL browsingHistory,externalText;
- (void)performKeyboardKey:(NSString *)key;
- (void)emitKeyboardKey:(int)code;
@end
@implementation DragonGamepadKeyboardController
- (BOOL)dragonGamepadForceSelection{return YES;}
- (void)viewDidLoad{
    [super viewDidLoad];self.view.backgroundColor=UIColor.clearColor;
    self.typed=[NSMutableString string];
    self.panel=[UIView new];
    self.panel.clipsToBounds=YES;
    self.panel.layer.cornerRadius=16;
    self.panel.layer.borderWidth=.75;
    self.panel.layer.borderColor=[UIColor colorWithWhite:1 alpha:.36].CGColor;
    UIVisualEffectView *glass=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    glass.frame=self.panel.bounds;
    glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    glass.contentView.backgroundColor=[UIColor colorWithRed:.14 green:.025 blue:.06 alpha:.48];
    glass.userInteractionEnabled=NO;
    [self.panel addSubview:glass];
    [self.view addSubview:self.panel];
    self.editingFavorite=-1;
    PLProfiles *profiles=PLProfiles.current;self.favoritesKey=[NSString stringWithFormat:@"dragon.chat.favorites.%@.%@",profiles.profilePath?:@"",profiles.selectedProfileName?:@"Default"];
    NSArray *stored=[NSUserDefaults.standardUserDefaults arrayForKey:self.favoritesKey];
    NSString *version=[PLProfiles resolveKeyForCurrentProfile:@"lastVersionId"]?:@"";
    BOOL legacy=[version containsString:@"1.7.10"]||[version containsString:@"1.8.9"]||[version containsString:@"1.12.2"];self.legacyAssignment=legacy;
    NSArray *defaults=@[legacy?@"/gamemode 0":@"/gamemode survival",legacy?@"/gamemode 1":@"/gamemode creative",legacy?@"/gamemode 2":@"/gamemode adventure",@"/time set day",@"/time set night",@"/weather clear"];
    self.favorites=[defaults mutableCopy];
    for(NSUInteger i=0;i<MIN(stored.count,self.favorites.count);i++)if([stored[i] isKindOfClass:NSString.class]&&[stored[i] length]<=100)self.favorites[i]=stored[i];
    [self rebuildKeys];
    if(!UIAccessibilityIsReduceMotionEnabled()){
        CABasicAnimation *slide=[CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
        slide.fromValue=@14;slide.toValue=@0;slide.duration=.18;
        slide.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        [self.panel.layer addAnimation:slide forKey:@"dragon.keyboard.slide"];
    }
}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];CGRect safe=self.view.safeAreaLayoutGuide.layoutFrame;
    BOOL landscape=safe.size.width>safe.size.height;
    CGFloat w=MIN(safe.size.width-12,landscape?MIN(520,safe.size.width*.68):480);
    CGFloat h=MIN(safe.size.height-10,landscape?MIN(198,MAX(152,safe.size.height*.37+22)):260);
    if(self.assignmentOpen){w=MIN(560,safe.size.width*.94);h=MIN(220,safe.size.height*.60);}
    self.panel.frame=CGRectMake(CGRectGetMidX(safe)-w*.5,CGRectGetMaxY(safe)-h-4,w,h);
    CGRect body=CGRectInset(self.panel.bounds,8,7);
    CGFloat header=MIN(34,body.size.height*.17);
    CGFloat sendWidth=self.sendKey?MIN(84,body.size.width*.24):0;
    self.commandHint.frame=CGRectMake(12,7,body.size.width-sendWidth-8,header);
    self.sendKey.frame=CGRectMake(CGRectGetMaxX(body)-sendWidth,7,sendWidth,header);
    body.origin.y+=header+4;body.size.height=MAX(1,body.size.height-header-4);
    self.rows.frame=body;
}
- (void)rebuildKeys{
    [self.sendKey removeFromSuperview];self.sendKey=nil;
    [self.rows removeFromSuperview];[self.commandHint removeFromSuperview];self.commandHint=nil;self.rows=[[UIStackView alloc] initWithFrame:CGRectInset(self.panel.bounds,5,5)];
    self.rows.axis=UILayoutConstraintAxisVertical;self.rows.distribution=UIStackViewDistributionFillEqually;self.rows.spacing=3;[self.panel addSubview:self.rows];
    {
        self.commandHint=[UILabel new];self.commandHint.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];self.commandHint.textColor=UIColor.whiteColor;self.commandHint.textAlignment=NSTextAlignmentCenter;self.commandHint.adjustsFontSizeToFitWidth=YES;[self.panel addSubview:self.commandHint];
        if(!self.assignmentOpen){
            self.commandHint.font=[UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
            self.commandHint.textAlignment=NSTextAlignmentLeft;
            self.commandHint.adjustsFontSizeToFitWidth=NO;
            self.commandHint.lineBreakMode=NSLineBreakByTruncatingHead;
            self.commandHint.accessibilityHint=localize(@"dragon.r7.history_hint",nil);
            self.sendKey=[UIButton buttonWithType:UIButtonTypeSystem];
            self.sendKey.accessibilityIdentifier=@"Enter";
            [self.sendKey setTitle:self.editingFavorite>=0?localize(@"dragon.r7.save",nil):@"☰  Enviar" forState:UIControlStateNormal];
            self.sendKey.tintColor=UIColor.whiteColor;
            self.sendKey.titleLabel.font=[UIFont boldSystemFontOfSize:12];
            self.sendKey.backgroundColor=[UIColor colorWithRed:.76 green:.055 blue:.16 alpha:1];
            self.sendKey.layer.cornerRadius=10;
            [self.sendKey addTarget:self action:@selector(pressKeyboardKey:) forControlEvents:UIControlEventTouchUpInside];
            [self.panel addSubview:self.sendKey];
        }
        [self refreshCommandHint];
    }
    if(self.assignmentOpen){
        if(self.assignmentPage==0){
            for(NSString *line in @[@"1234567890",@"QWERTYUIOP",@"ASDFGHJKL",@"ZXCVBNM"]){NSMutableArray *keys=[NSMutableArray new];for(NSUInteger i=0;i<line.length;i++){NSString *ch=[line substringWithRange:NSMakeRange(i,1)];[keys addObject:[NSString stringWithFormat:@"assign:%d:%@",(int)[ch characterAtIndex:0],ch]];}[self addRow:keys];}
        }else if(self.assignmentPage==1){
            for(int row=0;row<2;row++){NSMutableArray *keys=[NSMutableArray new];for(int i=0;i<6;i++){int f=row*6+i;[keys addObject:[NSString stringWithFormat:@"assign:%d:F%d",GLFW_KEY_F1+f,f+1]];}[self addRow:keys];}
            [self addRow:@[@"assign:32:Space",@"assign:257:Enter",@"assign:258:Tab",@"assign:259:Backspace",@"assign:260:Insert",@"assign:261:Delete"]];
            [self addRow:@[@"assign:268:Home",@"assign:269:End",@"assign:266:PgUp",@"assign:267:PgDn",@"assign:280:Caps",@"assign:284:Pause"]];
        }else if(self.assignmentPage==2){
            [self addRow:@[@"assign:265:↑",@"assign:264:↓",@"assign:263:←",@"assign:262:→"]];
            [self addRow:@[@"assign:341:Ctrl L",@"assign:345:Ctrl R",@"assign:340:Shift L",@"assign:344:Shift R"]];
            [self addRow:@[@"assign:342:Alt L",@"assign:346:Alt R",@"assign:343:Win L",@"assign:347:Win R"]];
            [self addRow:@[@"assign:44:,",@"assign:46:.",@"assign:47:/",@"assign:59:;",@"assign:45:-",@"assign:61:="]];
        }else{
            [self addRow:@[@"mouse:0:Mouse 1",@"mouse:1:Mouse 2",@"mouse:2:Mouse 3"]];
            [self addRow:@[@"assign:320:Num 0",@"assign:321:Num 1",@"assign:322:Num 2",@"assign:323:Num 3",@"assign:324:Num 4"]];
            [self addRow:@[@"assign:325:Num 5",@"assign:326:Num 6",@"assign:327:Num 7",@"assign:328:Num 8",@"assign:329:Num 9"]];
            [self addRow:@[@"assign:330:Num .",@"assign:331:Num /",@"assign:332:Num *",@"assign:333:Num -",@"assign:334:Num +",@"assign:335:Num Enter"]];
        }
        [self addRow:self.legacyAssignment?@[@"ASSIGN:NEXT",@"ASSIGN:NONE",@"ASSIGN:BACK"]:@[@"ASSIGN:MOD",@"ASSIGN:NEXT",@"ASSIGN:NONE",@"ASSIGN:BACK"]];[self.view setNeedsLayout];return;
    }
    if(self.editingFavorite<0){
        [self addRow:@[@"tab:0",@"tab:1",@"LB:CMD",@"tab:3",@"ASSIGN:OPEN"]];
    }
    if(self.browsingHistory){
        [self addRow:@[@"history:up",@"history:down"]];
        [self addRow:@[@"LB:ABC",localize(@"dragon.r5.close",nil)]];
        [self.view setNeedsLayout];return;
    }
    if(self.commandsOpen&&self.editingFavorite<0){
        for(NSUInteger i=0;i<self.favorites.count;i+=2)[self addRow:@[[NSString stringWithFormat:@"fav:%lu",(unsigned long)i],[NSString stringWithFormat:@"fav:%lu",(unsigned long)(i+1)]]];
        [self addRow:@[@"LB:ABC",localize(@"dragon.r5.close",nil)]];[self.view setNeedsLayout];return;
    }
    NSArray *letters=self.keyPage==1?@[@"1234567890",@"!@#$%&*()-",@"_+=/:;,.?"]:self.keyPage==2?(self.upper?@[@"ÁÀÂÃÉÊÍÓÔÕ",@"ÚÜÇÑÄËÏÖ",@"\"'<>[]{}\\|"]:@[@"áàâãéêíóôõ",@"úüçñäëïö",@"\"'<>[]{}\\|"]):(self.upper?@[@"QWERTYUIOP",@"ASDFGHJKLÇ",@"ZXCVBNM"]:@[@"qwertyuiop",@"asdfghjklç",@"zxcvbnm"]);
    for(NSString *line in letters){
        NSMutableArray *keys=[NSMutableArray new];for(NSUInteger i=0;i<line.length;i++)[keys addObject:[line substringWithRange:NSMakeRange(i,1)]];
        [self addRow:keys];
    }
    NSArray *footer=@[@"Shift",@",",localize(@"dragon.r5.space",nil),@".",@"⌫",localize(@"dragon.r5.close",nil)];
    [self addRow:footer];
    UIStackView *bottom=(UIStackView *)self.rows.arrangedSubviews.lastObject;
    bottom.distribution=UIStackViewDistributionFill;
    NSArray<UIView *> *views=bottom.arrangedSubviews;
    const CGFloat weights[]={1.0,.48,2.30,.48,1.12,1.12};
    for(NSUInteger i=1;i<views.count;i++){
        [views[i].widthAnchor constraintEqualToAnchor:views[0].widthAnchor multiplier:weights[i]].active=YES;
    }
    if(self.editingFavorite>=0)[self addRow:@[self.keyPage==0?@"123":self.keyPage==1?@"ÁÉÍ":@"ABC"]];
    [self.view setNeedsLayout];
}
- (void)addRow:(NSArray<NSString *> *)keys{
    UIStackView *row=[UIStackView new];row.axis=UILayoutConstraintAxisHorizontal;row.distribution=UIStackViewDistributionFillEqually;row.spacing=3;
    for(NSString *key in keys){
        UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];button.accessibilityIdentifier=key;NSString *label=key;
        if([key hasPrefix:@"assign:"]||[key hasPrefix:@"mouse:"])label=[key componentsSeparatedByString:@":"].lastObject;
        else if([key isEqual:@"ASSIGN:OPEN"])label=localize(@"dragon.r9.assign",nil);
        else if([key isEqual:@"ASSIGN:MOD"])label=@[@"Mod: —",@"Ctrl",@"Shift",@"Alt"][self.assignmentModifier];
        else if([key isEqual:@"ASSIGN:NEXT"])label=@[@"RB · ABC",@"RB · F1–12",@"RB · ↑↓",@"RB · Mouse"][self.assignmentPage];
        else if([key isEqual:@"ASSIGN:NONE"])label=@"NONE";
        else if([key isEqual:@"ASSIGN:BACK"])label=localize(@"dragon.r5.close",nil);
        if([key hasPrefix:@"fav:"]){NSUInteger index=[[key substringFromIndex:4] integerValue];if(index<self.favorites.count)label=self.favorites[index];}
        else if([key isEqual:@"LB:ABC"])label=@"ABC";
        if([key isEqual:@"Shift"])label=@"L3 Shift";
        else if([key isEqual:@"Enter"])label=self.editingFavorite>=0?localize(@"dragon.r7.save",nil):@"Menu · ↵";
        else if([@[@"123",@"ÁÉÍ",@"ABC"] containsObject:key])label=[@"RB · " stringByAppendingString:key];
        BOOL tab=[key hasPrefix:@"tab:"]||[key isEqual:@"LB:CMD"]||[key isEqual:@"ASSIGN:OPEN"];
        NSInteger current=self.commandsOpen?2:self.browsingHistory?3:self.keyPage==0?0:1;
        if([key isEqual:@"tab:0"])label=@"LB  ABC";
        if([key isEqual:@"tab:1"])label=self.keyPage==1?@"123 → ÁÉÍ":self.keyPage==2?@"ÁÉÍ → 123":@"123";
        if([key isEqual:@"LB:CMD"])label=@"Comandos";
        if([key isEqual:@"tab:3"])label=@"Histórico  RB";
        if([key isEqual:@"ASSIGN:OPEN"])label=@"Atribuir";
        if([key isEqual:@"history:up"])label=@"LT · Anterior";
        if([key isEqual:@"history:down"])label=@"RT · Próximo";
        if([key isEqual:@"⌫"])label=@"Ⓧ Apagar";
        if([key isEqual:localize(@"dragon.r5.close",nil)])label=@"Ⓑ Voltar";
        if([key isEqual:localize(@"dragon.r5.space",nil)])label=@"Ⓨ Espaço";
        [button setTitle:label forState:UIControlStateNormal];
        button.backgroundColor=tab?(current==(NSInteger)row.arrangedSubviews.count?[UIColor colorWithRed:.65 green:.08 blue:.16 alpha:.80]:UIColor.clearColor):[UIColor colorWithWhite:1 alpha:.12];
        button.layer.borderWidth=tab?0:.5;
        button.layer.borderColor=[UIColor colorWithWhite:1 alpha:.28].CGColor;
        button.tintColor=UIColor.whiteColor;button.layer.cornerRadius=6;button.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightMedium];button.titleLabel.adjustsFontSizeToFitWidth=YES;button.titleLabel.minimumScaleFactor=.6;
        if([key isEqual:localize(@"dragon.r5.space",nil)]||[key isEqual:@"⌫"]||[key isEqual:localize(@"dragon.r5.close",nil)]){
            UIColor *accent=[key isEqual:@"⌫"]?UIColor.systemBlueColor:[key isEqual:localize(@"dragon.r5.close",nil)]?UIColor.systemRedColor:UIColor.systemYellowColor;
            NSMutableAttributedString *legend=[[NSMutableAttributedString alloc] initWithString:label attributes:@{NSForegroundColorAttributeName:UIColor.whiteColor}];
            [legend addAttribute:NSForegroundColorAttributeName value:accent range:NSMakeRange(0,1)];
            [button setAttributedTitle:legend forState:UIControlStateNormal];
        }
        if([key hasPrefix:@"fav:"]){
            UILongPressGestureRecognizer *edit=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(editFavoriteByTouch:)];
            edit.cancelsTouchesInView=YES;
            [button addGestureRecognizer:edit];
        }
        [button addTarget:self action:@selector(pressKeyboardKey:) forControlEvents:UIControlEventTouchUpInside];[row addArrangedSubview:button];
    }
    [self.rows addArrangedSubview:row];
}
- (void)refreshCommandHint{
    if(self.assignmentOpen){self.commandHint.text=localize(self.legacyAssignment?@"dragon.r10.legacy_capture":@"dragon.r9.assign_hint",nil);return;}
    if(self.commandsOpen && self.editingFavorite<0){
        self.commandHint.text=@"A inserir · X editar · Segure para editar";
        self.commandHint.accessibilityHint=@"Mantenha o toque no comando para editar";
        self.commandHint.adjustsFontSizeToFitWidth=YES;
        self.commandHint.minimumScaleFactor=.75;
        return;
    }
    NSString *draft=self.editingFavorite>=0?self.favoriteDraft:self.typed;
    NSString *prefix=self.externalText&&self.editingFavorite<0?@"Histórico no jogo · ":@"";
    self.commandHint.text=[NSString stringWithFormat:@"%@%@│",prefix,draft?:@""];
}
- (BOOL)dragonRepeatDelete{return !self.assignmentOpen && !self.commandsOpen && !self.browsingHistory;}
- (void)stepHistory:(BOOL)previous {
    if(isGrabbing||self.editingFavorite>=0)return;
    [self emitKeyboardKey:previous?GLFW_KEY_DPAD_UP:GLFW_KEY_DPAD_DOWN];
    // Java owns the history. Do not pretend to know its returned text.
    self.externalText=YES;[self.typed setString:@""];[self refreshCommandHint];
}
- (void)emitKeyboardText:(NSString *)text{
    if(isGrabbing)return;
    [self.typed appendString:text];[self refreshCommandHint];
    for(NSUInteger i=0;i<text.length;i++){jchar ch=(jchar)[text characterAtIndex:i];if(isUseStackQueueCall)CallbackBridge_nativeSendCharMods(ch,0);else CallbackBridge_nativeSendChar(ch);}
}
- (void)emitKeyboardKey:(int)code{
    if(isGrabbing)return;CallbackBridge_nativeSendKey(code,0,1,0);CallbackBridge_nativeSendKey(code,0,0,0);
}
- (BOOL)dragonGamepadShortcut:(NSInteger)button focusedView:(UIView *)view{
    if(isGrabbing){[self dismissViewControllerAnimated:YES completion:nil];return YES;}
    if(self.assignmentOpen){
        if(button==GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER){self.assignmentPage=(self.assignmentPage+1)%4;[self rebuildKeys];return YES;}
        if(button==GLFW_GAMEPAD_BUTTON_LEFT_BUMPER){self.assignmentPage=(self.assignmentPage+3)%4;[self rebuildKeys];return YES;}
        if(button==GLFW_GAMEPAD_BUTTON_LEFT_THUMB){if(!self.legacyAssignment){self.assignmentModifier=(self.assignmentModifier+1)%4;[self rebuildKeys];}return YES;}
        if(button==GLFW_GAMEPAD_BUTTON_X||button==GLFW_GAMEPAD_BUTTON_Y||button==GLFW_GAMEPAD_BUTTON_START||button==GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER||button==GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER)return YES;
        if(button==GLFW_GAMEPAD_BUTTON_B){self.assignmentOpen=NO;[self rebuildKeys];return YES;}return NO;
    }
    if(button==GLFW_GAMEPAD_BUTTON_B&&self.editingFavorite>=0){self.editingFavorite=-1;self.favoriteDraft=nil;self.commandsOpen=YES;[self rebuildKeys];return YES;}
    if(self.editingFavorite<0&&(button==GLFW_GAMEPAD_BUTTON_LEFT_BUMPER||button==GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)){
        NSInteger page=self.commandsOpen?3:self.browsingHistory?4:self.keyPage;
        page=(page+(button==GLFW_GAMEPAD_BUTTON_LEFT_BUMPER?4:1))%5;
        self.commandsOpen=page==3;self.browsingHistory=page==4;self.keyPage=page<3?page:0;
        [self rebuildKeys];return YES;
    }
    if(button==GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER||button==GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER){
        if(!self.commandsOpen)[self stepHistory:button==GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER];
        return YES;
    }
    if(self.commandsOpen&&self.editingFavorite<0){
        if(button==GLFW_GAMEPAD_BUTTON_X&&[view.accessibilityIdentifier hasPrefix:@"fav:"]){
            NSUInteger i=[[view.accessibilityIdentifier substringFromIndex:4] integerValue];
            if(i<self.favorites.count){self.editingFavorite=i;self.favoriteDraft=[self.favorites[i] mutableCopy];self.commandsOpen=NO;self.keyPage=0;[self rebuildKeys];}
            return YES;
        }
        if(button==GLFW_GAMEPAD_BUTTON_START){[self performKeyboardKey:@"Enter"];return YES;}
        if(button==GLFW_GAMEPAD_BUTTON_X||button==GLFW_GAMEPAD_BUTTON_Y||button==GLFW_GAMEPAD_BUTTON_LEFT_THUMB||button==GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)return YES;
    }
    NSString *key=nil;
    if(button==GLFW_GAMEPAD_BUTTON_LEFT_THUMB)key=@"Shift";
    else if(button==GLFW_GAMEPAD_BUTTON_X)key=@"⌫";
    else if(button==GLFW_GAMEPAD_BUTTON_START)key=@"Enter";
    else if(button==GLFW_GAMEPAD_BUTTON_Y)key=localize(@"dragon.r5.space",nil);
    else if(button==GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)key=self.keyPage==0?@"123":self.keyPage==1?@"ÁÉÍ":@"ABC";
    if(!key)return NO;[self performKeyboardKey:key];return YES;
}
- (void)editFavoriteByTouch:(UILongPressGestureRecognizer *)press {
    if(press.state==UIGestureRecognizerStateBegan && self.commandsOpen && self.editingFavorite<0)
        [self dragonGamepadShortcut:GLFW_GAMEPAD_BUTTON_X focusedView:press.view];
}
- (void)pressKeyboardKey:(UIButton *)sender{[self performKeyboardKey:sender.accessibilityIdentifier];}
- (void)performKeyboardKey:(NSString *)key{
    if(isGrabbing){[self dismissViewControllerAnimated:YES completion:nil];return;}
    if([key hasPrefix:@"history:"]){[self stepHistory:[key isEqual:@"history:up"]];return;}
    if([key hasPrefix:@"tab:"]){
        self.commandsOpen=NO;self.browsingHistory=[key isEqual:@"tab:3"];
        self.keyPage=[key isEqual:@"tab:1"]?(self.keyPage==1?2:1):0;
        [self rebuildKeys];return;
    }
    if([key isEqual:@"ASSIGN:OPEN"]&&self.editingFavorite<0){self.browsingHistory=NO;self.assignmentOpen=YES;self.assignmentPage=0;self.assignmentModifier=0;self.commandsOpen=NO;[self rebuildKeys];return;}
    if(self.assignmentOpen){
        if([key isEqual:@"ASSIGN:MOD"]){self.assignmentModifier=(self.assignmentModifier+1)%4;[self rebuildKeys];return;}
        if([key isEqual:@"ASSIGN:NEXT"]){self.assignmentPage=(self.assignmentPage+1)%4;[self rebuildKeys];return;}
        if([key isEqual:@"ASSIGN:BACK"]){self.assignmentOpen=NO;[self rebuildKeys];return;}
        BOOL none=[key isEqual:@"ASSIGN:NONE"],mouse=[key hasPrefix:@"mouse:"],keyboard=[key hasPrefix:@"assign:"];
        if(!none&&!mouse&&!keyboard)return;
        NSArray *parts=[key componentsSeparatedByString:@":"];int code=none?GLFW_KEY_ESCAPE:[parts[1] intValue];
        const int modifierKeys[]={0,GLFW_KEY_LEFT_CONTROL,GLFW_KEY_LEFT_SHIFT,GLFW_KEY_LEFT_ALT};
        const int modifierMasks[]={0,GLFW_MOD_CONTROL,GLFW_MOD_SHIFT,GLFW_MOD_ALT};
        int modifier=none||self.legacyAssignment?0:modifierKeys[self.assignmentModifier],mask=none||self.legacyAssignment?0:modifierMasks[self.assignmentModifier];
        if(!mouse&&modifier==code){modifier=0;mask=0;}
        // Dispatch after the overlay closes, only to the waiting Java GUI.
        [self dismissViewControllerAnimated:NO completion:^{if(isGrabbing)return;
            if(modifier)CallbackBridge_nativeSendKey(modifier,0,1,0);
            if(mouse){CallbackBridge_nativeSendMouseButton(code,1,mask);CallbackBridge_nativeSendMouseButton(code,0,mask);}
            else {CallbackBridge_nativeSendKey(code,0,1,mask);CallbackBridge_nativeSendKey(code,0,0,mask);}
            if(modifier)CallbackBridge_nativeSendKey(modifier,0,0,0);
        }];return;
    }
    if([key isEqual:@"LB:ABC"]){self.commandsOpen=NO;self.browsingHistory=NO;self.keyPage=0;[self rebuildKeys];return;}
    if([key isEqual:@"LB:CMD"]&&self.editingFavorite<0){self.browsingHistory=NO;self.commandsOpen=!self.commandsOpen;[self rebuildKeys];return;}
    if([key hasPrefix:@"fav:"]){if(!self.commandsOpen||self.editingFavorite>=0)return;NSUInteger i=[[key substringFromIndex:4] integerValue];if(i<self.favorites.count){[self emitKeyboardText:self.favorites[i]];self.commandsOpen=NO;[self rebuildKeys];}return;}
    if([key isEqual:localize(@"dragon.r5.close",nil)]){if(self.editingFavorite>=0){self.editingFavorite=-1;self.favoriteDraft=nil;self.commandsOpen=YES;[self rebuildKeys];}else [self dismissViewControllerAnimated:YES completion:nil];return;}
    if([key isEqual:@"123"]||[key isEqual:@"ÁÉÍ"]||[key isEqual:@"ABC"]){self.keyPage=(self.keyPage+1)%3;[self rebuildKeys];return;}
    if([key isEqual:@"Shift"]){self.upper=!self.upper;
        if(self.keyPage!=1&&!self.browsingHistory)for(NSUInteger i=0;i<3;i++){
            UIStackView *row=(UIStackView *)self.rows.arrangedSubviews[i+(self.editingFavorite<0?1:0)];for(UIButton *button in row.arrangedSubviews){NSString *letter=self.upper?button.accessibilityIdentifier.uppercaseString:button.accessibilityIdentifier.lowercaseString;button.accessibilityIdentifier=letter;[button setTitle:letter forState:UIControlStateNormal];}
        }return;
    }
    if(self.editingFavorite>=0){
        if([key isEqual:@"Enter"]){
            if([self.favoriteDraft hasPrefix:@"/"]&&self.favoriteDraft.length>1&&self.favoriteDraft.length<=100){
                self.favorites[self.editingFavorite]=self.favoriteDraft.copy;[NSUserDefaults.standardUserDefaults setObject:self.favorites forKey:self.favoritesKey];self.editingFavorite=-1;self.favoriteDraft=nil;self.commandsOpen=YES;[self rebuildKeys];
            }else self.commandHint.text=localize(@"dragon.r7.invalid",nil);return;
        }
        if([key isEqual:@"⌫"]){if(self.favoriteDraft.length)[self.favoriteDraft deleteCharactersInRange:[self.favoriteDraft rangeOfComposedCharacterSequenceAtIndex:self.favoriteDraft.length-1]];}
        else {NSString *letter=[key isEqual:localize(@"dragon.r5.space",nil)]?@" ":key;if(letter.length==1&&self.favoriteDraft.length<100)[self.favoriteDraft appendString:letter];}
        [self refreshCommandHint];return;
    }
    if([key isEqual:@"⌫"]||[key isEqual:@"Enter"]){
        int code=[key isEqual:@"⌫"]?GLFW_KEY_BACKSPACE:GLFW_KEY_ENTER;
        CallbackBridge_nativeSendKey(code,0,1,0);CallbackBridge_nativeSendKey(code,0,0,0);
        if(code==GLFW_KEY_BACKSPACE&&self.typed.length){
            [self.typed deleteCharactersInRange:[self.typed rangeOfComposedCharacterSequenceAtIndex:self.typed.length-1]];
            [self refreshCommandHint];
        }
        if(code==GLFW_KEY_ENTER)[self dismissViewControllerAnimated:YES completion:nil];return;
    }
    if([key isEqual:localize(@"dragon.r5.space",nil)])key=@" ";
    if(key.length==1)[self emitKeyboardText:key];
}
@end

@interface SurfaceViewController ()<UITextFieldDelegate, UIGestureRecognizerDelegate> {
}

@property(nonatomic) NSDictionary* metadata;
@property(nonatomic, strong) DragonFloatingStick *floatingStick;
@property(nonatomic, strong) DragonGamepadMonitor *dragonGamepadMonitor;
@property(nonatomic,strong) CADisplayLink *dragonInputLink;
@property(nonatomic) BOOL dragonMonitorEnabled;
@property(nonatomic) BOOL dragonPerformanceEnabled,dragonPerformanceSampling;
@property(nonatomic,strong) DragonProfiler *dragonProfiler;
@property(nonatomic) double dragonNextHUD,dragonNextPolicy;
@property(nonatomic) int dragonHUDRate,dragonCurrentCap;
@property(nonatomic) BOOL dragonGuardEnabled;
@property(nonatomic) DragonHeatPolicy dragonHeat;
@property(nonatomic,strong) UILabel *dragonPerformanceLabel;
@property(nonatomic,strong) UILabel *dragonGuideLabel;
@property(nonatomic) CFTimeInterval dragonPerformanceLastSample;
@property(nonatomic) uint64_t dragonPerformanceLastSwaps;

@property(nonatomic) TrackedTextField *inputTextField;
@property(nonatomic) BOOL dragonGamepadKeyboardOpened;
@property(nonatomic,strong) UILabel *dragonSlotHint;
@property(nonatomic) double dragonSlotPitch;
@property(nonatomic) NSMutableArray* swipeableButtons;
@property(nonatomic) ControlButton* swipingButton;
@property(nonatomic) UITouch *primaryTouch, *hotbarTouch;

@property(nonatomic) UILongPressGestureRecognizer* longPressGesture, *longPressTwoGesture;
@property(nonatomic) UITapGestureRecognizer *tapGesture, *doubleTapGesture;

@property(nonatomic) id mouseConnectCallback, mouseDisconnectCallback;
@property(nonatomic) id controllerConnectCallback, controllerDisconnectCallback;

@property(nonatomic) CGFloat screenScale;
@property(nonatomic) CGFloat mouseSpeed;
@property(nonatomic) CGRect clickRange;
@property(nonatomic) BOOL isMacCatalystApp, shouldHideControlsFromRecording,
    shouldTriggerClick, shouldTriggerHaptic, slideableHotbar, toggleHidden;

@property(nonatomic) BOOL enableMouseGestures, enableHotbarGestures;

@property(nonatomic) UIImpactFeedbackGenerator *lightHaptic;
@property(nonatomic) UIImpactFeedbackGenerator *mediumHaptic;

@end

@implementation SurfaceViewController

- (instancetype)initWithMetadata:(NSDictionary *)metadata {
    self = [super init];
    self.metadata = metadata;
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    isControlModifiable = NO;
    self.isMacCatalystApp = NSProcessInfo.processInfo.isMacCatalystApp;
    // Load MetalHUD library
    dlopen("/usr/lib/libMTLHud.dylib", 0);

    self.lightHaptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:(UIImpactFeedbackStyleLight)];
    self.mediumHaptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:(UIImpactFeedbackStyleMedium)];

    //setPrefBool(@"internal.internal_launch_on_boot", NO);

    UIApplication.sharedApplication.idleTimerDisabled = YES;
    BOOL isTVOS = realUIIdiom == UIUserInterfaceIdiomTV;
    if (!isTVOS) {
        [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
        [self setNeedsUpdateOfHomeIndicatorAutoHidden];
    }

    // Perform Gamepad joystick ticking, while also controlling frame rate?
    __weak SurfaceViewController *weakMonitorOwner = self;
    id tickInput = ^{
        [GyroInput tick];
        [ControlJoystick tickMenuCursor];
        [ControllerInput tick];
        if([weakMonitorOwner dragonShouldUpdateInputDisplay])[weakMonitorOwner dragonTickGamepadMonitor];
        [weakMonitorOwner dragonTickPerformance];
    };
    CADisplayLink *displayLink = [CADisplayLink displayLinkWithTarget:tickInput selector:@selector(invoke)];
    if (@available(iOS 15.0, tvOS 15.0, *)) {
        if(getPrefBool(@"video.max_framerate")) {
            displayLink.preferredFrameRateRange = CAFrameRateRangeMake(30, 120, 120);
        } else {
            displayLink.preferredFrameRateRange = CAFrameRateRangeMake(30, 60, 60);
        }
    }
    [self.dragonInputLink invalidate];
    self.dragonInputLink=displayLink;
    displayLink.paused=YES;
    [displayLink addToRunLoop:NSRunLoop.currentRunLoop forMode:NSRunLoopCommonModes];

    CGFloat screenScale = UIScreen.mainScreen.scale;

    [self updateSavedResolution];

    self.rootView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width + 30.0, self.view.frame.size.height)];
    [self.view addSubview:self.rootView];

    self.ctrlView = [[ControlLayout alloc] initWithFrame:getSafeArea(self.view.frame)];

    [self performSelector:@selector(initCategory_Navigation)];
    
    self.surfaceView = [[GameSurfaceView alloc] initWithFrame:self.view.frame];
    self.surfaceView.layer.contentsScale = screenScale * resolutionScale;
    self.surfaceView.layer.magnificationFilter = self.surfaceView.layer.minificationFilter = kCAFilterNearest;
    self.surfaceView.multipleTouchEnabled = YES;
    pojavWindow = self.surfaceView;

    self.touchView = [[UIView alloc] initWithFrame:self.view.frame];
    self.touchView.backgroundColor = [UIColor colorWithRed:0 green:0 blue:0 alpha:1];
    self.touchView.multipleTouchEnabled = YES;
    [self.touchView addSubview:self.surfaceView];

    [self.rootView addSubview:self.touchView];
    [self.rootView addSubview:self.ctrlView];
    if (!isTVOS && getPrefBool(@"control.dragon_floating_joystick")) {
        self.floatingStick = [[DragonFloatingStick alloc] initWithFrame:self.ctrlView.frame];
        self.floatingStick.autoresizingMask = UIViewAutoresizingNone;
        __weak SurfaceViewController *weakSelf = self;
        self.floatingStick.canStart = ^BOOL{
            SurfaceViewController *owner = weakSelf;
            return owner && [owner dragonFloatingAvailable] && !owner.toggleHidden &&
                !owner.ctrlView.hidden && owner.menuView.hidden &&
                !owner.presentedViewController && !owner.inputTextField.isFirstResponder &&
                UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        };
        [self.rootView insertSubview:self.floatingStick belowSubview:self.ctrlView];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonKeyboardChanged:)
            name:GCKeyboardDidConnectNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonKeyboardChanged:)
            name:GCKeyboardDidDisconnectNotification object:nil];
    }

    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonApplicationWillResign:)
        name:UIApplicationWillResignActiveNotification object:nil];
    [self performSelector:@selector(setupCategory_Navigation)];
    self.dragonGamepadMonitor = [[DragonGamepadMonitor alloc] initWithFrame:CGRectZero];
    [self.view insertSubview:self.dragonGamepadMonitor aboveSubview:self.rootView];
    self.dragonPerformanceLabel=[UILabel new];self.dragonPerformanceLabel.hidden=YES;self.dragonPerformanceLabel.userInteractionEnabled=NO;
    self.dragonPerformanceLabel.backgroundColor=[UIColor colorWithRed:.10 green:.065 blue:.075 alpha:.87];self.dragonPerformanceLabel.textColor=[UIColor colorWithRed:.96 green:.88 blue:.81 alpha:1];
    self.dragonPerformanceLabel.font=[UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightMedium];self.dragonPerformanceLabel.textAlignment=NSTextAlignmentCenter;self.dragonPerformanceLabel.numberOfLines=1;self.dragonPerformanceLabel.adjustsFontSizeToFitWidth=YES;self.dragonPerformanceLabel.minimumScaleFactor=.75;
    self.dragonPerformanceLabel.layer.cornerRadius=12;
    self.dragonPerformanceLabel.layer.borderWidth=.6;
    self.dragonPerformanceLabel.layer.borderColor=[UIColor colorWithWhite:1 alpha:.42].CGColor;
    self.dragonPerformanceLabel.clipsToBounds=YES;
    [self.view insertSubview:self.dragonPerformanceLabel aboveSubview:self.rootView];
    UILabel *guide=[UILabel new];
    guide.hidden=YES;
    guide.userInteractionEnabled=NO;
    guide.font=[UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightSemibold];
    guide.textColor=[UIColor colorWithRed:1 green:.91 blue:.79 alpha:1];
    guide.backgroundColor=[UIColor colorWithRed:.22 green:.055 blue:.09 alpha:.95];
    guide.textAlignment=NSTextAlignmentCenter;
    guide.adjustsFontSizeToFitWidth=YES;
    guide.minimumScaleFactor=.76;
    guide.layer.cornerRadius=13;
    guide.clipsToBounds=YES;
    self.dragonGuideLabel=guide;
    [self.view insertSubview:guide aboveSubview:self.dragonPerformanceLabel];

    
    UIHoverGestureRecognizer *hoverGesture = [[NSClassFromString(@"UIHoverGestureRecognizer") alloc] initWithTarget:self action:@selector(surfaceOnHover:)];
    [self.touchView addGestureRecognizer:hoverGesture];

    self.tapGesture = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(surfaceOnClick:)];
    self.tapGesture.allowedTouchTypes = @[@(UITouchTypeDirect)];
    self.tapGesture.delegate = self;
    self.tapGesture.numberOfTapsRequired = 1;
    self.tapGesture.numberOfTouchesRequired = 1;
    self.tapGesture.cancelsTouchesInView = NO;
    [self.touchView addGestureRecognizer:self.tapGesture];

    self.doubleTapGesture = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(surfaceOnDoubleClick:)];
    self.doubleTapGesture.allowedTouchTypes = @[@(UITouchTypeDirect)];
    self.doubleTapGesture.delegate = self;
    self.doubleTapGesture.numberOfTapsRequired = 2;
    self.doubleTapGesture.numberOfTouchesRequired = 1;
    self.doubleTapGesture.cancelsTouchesInView = NO;
    [self.touchView addGestureRecognizer:self.doubleTapGesture];

    self.longPressGesture = [[UILongPressGestureRecognizer alloc]
        initWithTarget:self action:@selector(surfaceOnLongpress:)];
    self.longPressGesture.allowedTouchTypes = @[@(UITouchTypeDirect)];
    self.longPressGesture.cancelsTouchesInView = NO;
    self.longPressGesture.delegate = self;
    [self.touchView addGestureRecognizer:self.longPressGesture];
    
    self.longPressTwoGesture = [[UILongPressGestureRecognizer alloc]initWithTarget:self action:@selector(keyboardGesture:)];
    self.longPressTwoGesture.numberOfTouchesRequired = 2;
    self.longPressTwoGesture.allowedTouchTypes = @[@(UITouchTypeDirect)];
    self.longPressTwoGesture.cancelsTouchesInView = NO;
    self.longPressTwoGesture.delegate = self;
    [self.touchView addGestureRecognizer:self.longPressTwoGesture];

    self.scrollPanGesture = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(surfaceOnTouchesScroll:)];
    self.scrollPanGesture.allowedTouchTypes = @[@(UITouchTypeDirect)];
    self.scrollPanGesture.delegate = self;
    self.scrollPanGesture.minimumNumberOfTouches = 2;
    self.scrollPanGesture.maximumNumberOfTouches = 2;
    [self.touchView addGestureRecognizer:self.scrollPanGesture];

    // Virtual mouse
    virtualMouseEnabled = getPrefBool(@"control.virtmouse_enable");
    virtualMouseFrame = CGRectMake(self.view.frame.size.width / 2, self.view.frame.size.height / 2, 18, 27);
    self.mousePointerView = [[UIImageView alloc] initWithFrame:virtualMouseFrame];
    self.mousePointerView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleRightMargin |UIViewAutoresizingFlexibleBottomMargin;
    self.mousePointerView.hidden = !virtualMouseEnabled;
    self.mousePointerView.userInteractionEnabled = NO;
    DragonInstallSelectionDot(self.mousePointerView);
    [self.touchView addSubview:self.mousePointerView];

    self.inputTextField = [[TrackedTextField alloc] initWithFrame:CGRectMake(0, -32.0, self.view.frame.size.width, 30.0)];
    self.inputTextField.backgroundColor = UIColor.secondarySystemBackgroundColor;
    self.inputTextField.delegate = self;
    self.inputTextField.font = [UIFont fontWithName:@"Menlo-Regular" size:20];
    self.inputTextField.clearsOnBeginEditing = YES;
    self.inputTextField.textAlignment = NSTextAlignmentCenter;
    self.inputTextField.sendChar = ^(jchar keychar){
        CallbackBridge_nativeSendChar(keychar);
    };
    self.inputTextField.sendCharMods = ^(jchar keychar, int mods){
        CallbackBridge_nativeSendCharMods(keychar, mods);
    };
    self.inputTextField.sendKey = ^(int key, int scancode, int action, int mods) {
        CallbackBridge_nativeSendKey(key, scancode, action, mods);
    };

    self.swipeableButtons = [[NSMutableArray alloc] init];

    [KeyboardInput initKeycodeTable];
    self.mouseConnectCallback = [[NSNotificationCenter defaultCenter] addObserverForName:GCMouseDidConnectNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        [self dragonCancelFloatingMovement];
        NSLog(@"Input: Mouse connected!");
        GCMouse* mouse = note.object;
        [self registerMouseCallbacks:mouse];
        self.mousePointerView.hidden = isGrabbing || !virtualMouseEnabled;
        [self setNeedsUpdateOfPrefersPointerLocked];
    }];
    self.mouseDisconnectCallback = [[NSNotificationCenter defaultCenter] addObserverForName:GCMouseDidDisconnectNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        NSLog(@"Input: Mouse disconnected!");
        GCMouse* mouse = note.object;
        mouse.mouseInput.mouseMovedHandler = nil;
        mouse.mouseInput.leftButton.pressedChangedHandler = nil;
        mouse.mouseInput.middleButton.pressedChangedHandler = nil;
        mouse.mouseInput.rightButton.pressedChangedHandler = nil;
        [mouse.mouseInput.auxiliaryButtons makeObjectsPerformSelector:@selector(setPressedChangedHandler:) withObject:nil];
        [self setNeedsUpdateOfPrefersPointerLocked];
        if (getPrefBool(@"controll.hardware_hide")) {
            self.ctrlView.hidden = NO;
        }
    }];
    if (GCMouse.current != nil) {
        [self registerMouseCallbacks:GCMouse.current];
    }
    

    // TODO: deal with multiple controllers by letting users decide which one to use?
    self.controllerConnectCallback = [[NSNotificationCenter defaultCenter] addObserverForName:GCControllerDidConnectNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        [self dragonCancelFloatingMovement];
        NSLog(@"Input: Controller connected!");
        GCController* controller = note.object;
        if(!controller.extendedGamepad)return;
        [ControllerInput initKeycodeTable];
        [ControllerInput registerControllerCallbacks:controller];
        self.mousePointerView.hidden = isGrabbing;
        virtualMouseEnabled = YES;
        if (getPrefBool(@"control.hardware_hide")) {
            self.ctrlView.hidden = YES;
        }
        if (self.floatingStick) [self updateControlHiddenState:self.toggleHidden];
    }];
    self.controllerDisconnectCallback = [[NSNotificationCenter defaultCenter] addObserverForName:GCControllerDidDisconnectNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        NSLog(@"Input: Controller disconnected!");
        GCController* controller = note.object;
        [ControllerInput unregisterControllerCallbacks:controller];
        if (getPrefBool(@"control.hardware_hide")) {
            self.ctrlView.hidden = NO;
        }
        if (self.floatingStick) [self updateControlHiddenState:self.toggleHidden];
    }];
    for(GCController *controller in GCController.controllers)if(controller.extendedGamepad){
        [ControllerInput registerControllerCallbacks:controller];
        self.mousePointerView.hidden=isGrabbing;virtualMouseEnabled=YES;
        if(getPrefBool(@"control.hardware_hide"))self.ctrlView.hidden=YES;
        break;
    }

    [self.rootView addSubview:self.inputTextField];

    [self performSelector:@selector(initCategory_LogView)];

    // [self setPreferredFramesPerSecond:1000];
    [self updateJetsamControl];
    [self updatePreferenceChanges];
    [self loadCustomControls];

    if (UIApplication.sharedApplication.connectedScenes.count > 1 &&
      getPrefBool(@"video.fullscreen_airplay")) {
        [self switchToExternalDisplay];
    }

    [self launchMinecraft];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [ControllerInput setGameSurfaceVisible:YES];
    self.dragonInputLink.paused=NO;
    [self setNeedsUpdateOfPrefersPointerLocked];
}
- (void)dealloc {
    [_dragonInputLink invalidate];
}
- (void)viewWillDisappear:(BOOL)animated {
    DragonSetFrameCap(_dragonCurrentCap=0);
    self.dragonInputLink.paused=YES;
    [self.dragonGamepadMonitor updateController:nil];
    [self dragonStopPerformance];
    [ControlJoystick resetMenuCursor];
    [ControllerInput setGameSurfaceVisible:NO];
    [ControllerInput reset];
    [self dragonCancelFloatingMovement];
    [super viewWillDisappear:animated];
}
- (BOOL)dragonFloatingAvailable {
    return self.floatingStick != nil && isGrabbing &&
        GCController.controllers.count == 0 && GCKeyboard.coalescedKeyboard == nil;
}
- (void)dragonCancelFloatingMovement {
    [self.floatingStick cancelMovement];
}
- (void)dragonApplicationWillResign:(NSNotification *)note {
    DragonSetFrameCap(_dragonCurrentCap=0);
    [self dragonStopPerformance];
    [ControlJoystick resetMenuCursor];
    [ControllerInput suspendHomeCapture];
    [ControllerInput reset];
    [self dragonCancelFloatingMovement];
}
- (void)dragonKeyboardChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self dragonCancelFloatingMovement];
        [self updateControlHiddenState:self.toggleHidden];
    });
}

- (void)updateAudioSettings {
    NSError *sessionError = nil;
    AVAudioSessionCategory category;
    AVAudioSessionCategoryOptions options = 0;
    if(getPrefBool(@"video.allow_microphone")) {
        category = AVAudioSessionCategoryPlayAndRecord;
        options |= AVAudioSessionCategoryOptionAllowAirPlay | AVAudioSessionCategoryOptionAllowBluetoothA2DP | AVAudioSessionCategoryOptionDefaultToSpeaker;
    } else if(getPrefBool(@"video.silence_with_switch")) {
        category = AVAudioSessionCategorySoloAmbient;
    } else {
        category = AVAudioSessionCategoryPlayback;
    }
    if(!getPrefBool(@"video.silence_other_audio")) {
        options |= AVAudioSessionCategoryOptionMixWithOthers;
    }
    AVAudioSession *session = AVAudioSession.sharedInstance;
    [session setCategory:category withOptions:options error:&sessionError];
    [session setActive:YES error:&sessionError];
}

- (void)updateJetsamControl {
    if (!getEntitlementValue(@"com.apple.private.memorystatus")) {
        return;
    }
    // More 1024MB is necessary for other memory regions (native, Java GC, etc.)
    int limit = getPrefInt(@"java.allocated_memory") + 1024;
    if (memorystatus_control(MEMORYSTATUS_CMD_SET_JETSAM_TASK_LIMIT, getpid(), limit, NULL, 0) == -1) {
        NSLog(@"Failed to set Jetsam task limit: error: %s", strerror(errno));
    } else {
        NSLog(@"Successfully set Jetsam task limit");
    }
}

- (void)updatePreferenceChanges {
    [ControllerInput reloadMenuPreferences];
    self.dragonMonitorEnabled = getPrefBool(@"control.dragon_gamepad_monitor");
    [self dragonRefreshPerformanceVisibility];
    [self dragonLayoutGamepadMonitor];
    [self dragonTickGamepadMonitor];
    // Update UITextField auto correction
    if (getPrefBool(@"debug.debug_auto_correction")) {
        self.inputTextField.autocorrectionType = UITextAutocorrectionTypeDefault;
    } else {
        self.inputTextField.autocorrectionType = UITextAutocorrectionTypeNo;
    }

    BOOL gyroEnabled = getPrefBool(@"control.gyroscope_enable");
    BOOL gyroInvertX = getPrefBool(@"control.gyroscope_invert_x_axis");
    int gyroSensitivity = getPrefInt(@"control.gyroscope_sensitivity");
    [GyroInput updateSensitivity:gyroEnabled?gyroSensitivity:0 invertXAxis:gyroInvertX];

    self.mouseSpeed = getPrefFloat(@"control.mouse_speed") / 100.0;

    virtualMouseEnabled = getPrefBool(@"control.virtmouse_enable") || [ControllerInput activeControllerForMonitoring]!=nil;
    self.mousePointerView.hidden = isGrabbing || !virtualMouseEnabled;

    // Update virtual mouse scale
    CGFloat mouseScale = getPrefFloat(@"control.mouse_scale") / 100.0;
    virtualMouseFrame = CGRectMake(self.view.frame.size.width / 2, self.view.frame.size.height / 2, 18.0 * mouseScale, 27 * mouseScale);
    self.mousePointerView.frame = virtualMouseFrame;

    self.shouldHideControlsFromRecording = getPrefFloat(@"control.recording_hide");
    [self.ctrlView hideViewFromCapture:self.shouldHideControlsFromRecording];
    if ([self.dragonMenuHandle.layer respondsToSelector:@selector(disableUpdateMask)]) {
        self.dragonMenuHandle.layer.disableUpdateMask = self.shouldHideControlsFromRecording ? ((1 << 1) | (1 << 4)) : 0;
    }
    self.ctrlView.frame = [self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue]?self.view.bounds:getSafeArea(self.view.frame);
    [self.floatingStick reloadPreferences];
    self.floatingStick.frame = getSafeArea(self.view.frame);
    if ([self.floatingStick.layer respondsToSelector:@selector(disableUpdateMask)]) {
        self.floatingStick.layer.disableUpdateMask = self.shouldHideControlsFromRecording ? ((1 << 1) | (1 << 4)) : 0;
    }

    // Update gestures state
    self.slideableHotbar = getPrefBool(@"control.slideable_hotbar");
    self.enableMouseGestures = getPrefBool(@"control.gesture_mouse");
    self.enableHotbarGestures = getPrefBool(@"control.gesture_hotbar");
    self.shouldTriggerHaptic = !getPrefBool(@"control.disable_haptics");

    self.scrollPanGesture.enabled = self.enableMouseGestures;
    self.doubleTapGesture.enabled = self.enableHotbarGestures;
    self.longPressGesture.minimumPressDuration = getPrefFloat(@"control.press_duration") / 1000.0;

    // Update audio settings
    [self updateAudioSettings];
    // Update resolution
    [self updateSavedResolution];
    // Update performance HUD visibility
    if (@available(iOS 16, tvOS 16, *)) {
        if ([self.surfaceView.layer isKindOfClass:CAMetalLayer.class]) {
            BOOL perfHUDEnabled = getPrefBool(@"video.performance_hud");
            ((CAMetalLayer *)self.surfaceView.layer).developerHUDProperties = perfHUDEnabled ? @{@"mode": @"default"} : nil;
        }
    }
    // Update pointer lock state
    [self setNeedsUpdateOfPrefersPointerLocked];
}

- (void)updateSavedResolution {
    for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes.allObjects) {
        self.screenScale = scene.screen.scale;
        if (scene.session.role != UIWindowSceneSessionRoleApplication) {
            break;
        }
    }

    if (self.surfaceView.superview != nil) {
        self.surfaceView.frame = self.surfaceView.superview.frame;
    }

    resolutionScale = getPrefFloat(@"video.resolution") / 100.0;
    self.surfaceView.layer.contentsScale = self.screenScale * resolutionScale;

    physicalWidth = roundf(self.surfaceView.frame.size.width * self.screenScale);
    physicalHeight = roundf(self.surfaceView.frame.size.height * self.screenScale);
    windowWidth = roundf(physicalWidth * resolutionScale);
    windowHeight = roundf(physicalHeight * resolutionScale);
    // Resolution should not be odd
    if ((windowWidth % 2) != 0) {
        --windowWidth;
    }
    if ((windowHeight % 2) != 0) {
        --windowHeight;
    }
    CallbackBridge_nativeSendScreenSize(windowWidth, windowHeight);
}

- (void)updateControlHiddenState:(BOOL)hide {
    BOOL floating = [self dragonFloatingAvailable];
    BOOL smart=DragonSmartEnabled(self.ctrlView.layoutDictionary);
    if (!floating || hide || self.ctrlView.hidden) [self dragonCancelFloatingMovement];
    unsigned context=isGrabbing?1:2;
    unsigned activeMode=isGrabbing?(self.ctrlView.dragonSmartMode?:1):(self.ctrlView.dragonSmartMenuMode?:65536);
    [self.ctrlView dragonApplyGeometryMode:smart?activeMode:0];
    for (UIView *view in self.ctrlView.dragonControlButtons) {
        ControlButton *button = (ControlButton *)view;
        if (!button.canBeHidden) continue;
        BOOL hidden = hide || !(
            (isGrabbing && [button.properties[@"displayInGame"] boolValue]) ||
            (!isGrabbing && [button.properties[@"displayInMenu"] boolValue]));
        if (floating && DragonIsSimpleMovementButton(button)) hidden = YES;
        if(smart){
            NSDictionary *parent=[button isKindOfClass:ControlSubButton.class]?((ControlSubButton *)button).parentDrawer.properties:nil;
            hidden=hide||!DragonSmartContextVisible(button.properties,parent,self.ctrlView.layoutDictionary,activeMode,context);
            if(floating&&DragonIsSimpleMovementButton(button))hidden=YES;
        }
        if (!hidden && ![button isKindOfClass:ControlSubButton.class]) {
            button.hidden = hidden;
            if ([button isKindOfClass:ControlDrawer.class]) {
                [(ControlDrawer *)button restoreButtonVisibility];
            }
        } else if (hidden) {
            button.hidden = hidden;
        }
    }
    if (smart) {
        for (ControlButton *button in self.ctrlView.dragonControlButtons) if ([button isKindOfClass:ControlDrawer.class]) {
            ControlDrawer *drawer=(ControlDrawer *)button;
            if (hide || drawer.hidden) drawer.areButtonsVisible=NO;
            [drawer restoreButtonVisibility];
        }
    }
}

- (void)updateGrabState {
    [ControlJoystick resetMenuCursor];
    [self dragonCancelFloatingMovement];
    // Close only a keyboard opened by the gamepad when gameplay resumes.
    if(isGrabbing&&self.dragonGamepadKeyboardOpened){[self.inputTextField resignFirstResponder];self.dragonGamepadKeyboardOpened=NO;}
    // Update cursor position
    if (isGrabbing == JNI_TRUE) {
        CGFloat screenScale = self.surfaceView.layer.contentsScale;
        CallbackBridge_nativeSendCursorPos(ACTION_DOWN, lastVirtualMousePoint.x * screenScale, lastVirtualMousePoint.y * screenScale);
        virtualMouseFrame.origin.x = self.view.frame.size.width / 2;
        virtualMouseFrame.origin.y = self.view.frame.size.height / 2;
        self.mousePointerView.frame = virtualMouseFrame;
    }
    self.scrollPanGesture.enabled = !isGrabbing;
    self.mousePointerView.hidden = isGrabbing || !virtualMouseEnabled;
    [self setNeedsUpdateOfPrefersPointerLocked];

    // Update buttons visibility
    [self updateControlHiddenState:self.floatingStick ? self.toggleHidden : NO];
}

- (void)launchMinecraft {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        int minVersion = [self.metadata[@"javaVersion"][@"majorVersion"] intValue];
        if (minVersion == 0) {
            minVersion = [self.metadata[@"javaVersion"][@"version"] intValue];
        }
        launchJVM(
            BaseAuthenticator.current.authData[@"username"],
            self.metadata,
            windowWidth, windowHeight,
            minVersion
        );
    });
}

- (NSArray<UIMenuElement *> *)dragonSmartActionsForButton:(ControlButton *)button {
    __weak SurfaceViewController *owner=self;
    __weak ControlButton *selector=button;
    __weak NSDictionary *sourceLayout=self.ctrlView.layoutDictionary;
    NSMutableArray *actions=[NSMutableArray new];
    NSMutableArray *rows=[DragonSmartActiveModes(self.ctrlView.layoutDictionary) mutableCopy];
    [rows addObject:@{@"id":@65536,@"name":localize(@"dragon.smart.all_controls",nil),@"icon":@"square.stack"}];
    for (NSDictionary *row in rows) {
        unsigned mode=[row[@"id"] unsignedIntValue];
        UIAction *a=[UIAction actionWithTitle:row[@"name"] image:[UIImage systemImageNamed:row[@"icon"]] identifier:nil handler:^(__kindof UIAction *action){
            // UIKit can temporarily reparent the button and add private views while presenting its menu.
            // Apply on the main queue, tied to the original layout rather than transient view ancestry.
            dispatch_async(dispatch_get_main_queue(), ^{
                SurfaceViewController *host=owner;
                ControlButton *control=selector;
                NSDictionary *layout=sourceLayout;
                if(!host||!control||!layout||host.ctrlView.layoutDictionary!=layout||!DragonSmartEnabled(layout))return;
                unsigned scope=DragonSmartModeScope(layout,mode);
                unsigned oldGame=host.ctrlView.dragonSmartMode?:1,oldMenu=host.ctrlView.dragonSmartMenuMode?:65536;
                unsigned newGame=(scope&1)?mode:oldGame,newMenu=(scope&2)?mode:oldMenu;
                if(oldGame==newGame&&oldMenu==newMenu)return;
                BOOL affectsCurrent=isGrabbing?oldGame!=newGame:oldMenu!=newMenu;
                if(affectsCurrent){
                    if(host.swipingButton)return;
                    for(ControlButton *c in host.ctrlView.dragonControlButtons){
                        if(c==control)continue;
                        if(c.isTracking||c.isToggleOn)return;
                    }
                }
                host.ctrlView.dragonSmartMode=newGame;host.ctrlView.dragonSmartMenuMode=newMenu;
                if(!affectsCurrent)return;
                for(ControlButton *c in host.ctrlView.dragonControlButtons)if([c isKindOfClass:ControlDrawer.class]){
                    ((ControlDrawer *)c).areButtonsVisible=NO;
                }
                [host updateControlHiddenState:host.toggleHidden];
                control.accessibilityLabel=DragonSmartLayoutModeTitle(layout,mode);
                NSLog(@"[DragonSmartHUD] Mode changed to %u",mode);
                if(@available(iOS 15.0,*)) {
                    // The deferred provider supplies fresh checkmarks the next time the menu opens.
                }else if(control.superview==host.ctrlView)[host dragonSmartModeMenu:control];
            });
        }];
        unsigned scope=DragonSmartModeScope(self.ctrlView.layoutDictionary,mode);
        BOOL selected=((scope&1)&&(self.ctrlView.dragonSmartMode?:1)==mode)||((scope&2)&&(self.ctrlView.dragonSmartMenuMode?:65536)==mode);
        a.state=selected?UIMenuElementStateOn:UIMenuElementStateOff;
        [actions addObject:a];
    }
    return actions.copy;
}
- (void)dragonSmartModeMenu:(ControlButton *)button {
    if(@available(iOS 15.0,*)){
        __weak SurfaceViewController *owner=self;
        __weak ControlButton *selector=button;
        UIDeferredMenuElement *items=[UIDeferredMenuElement elementWithUncachedProvider:^(void (^completion)(NSArray<UIMenuElement *> *)){
            SurfaceViewController *host=owner;
            ControlButton *control=selector;
            completion(host&&control?[host dragonSmartActionsForButton:control]:@[]);
        }];
        button.menu=[UIMenu menuWithTitle:localize(@"dragon.smart.modes",nil) children:@[items]];
    }else{
        button.menu=[UIMenu menuWithTitle:DragonSmartLayoutModeTitle(self.ctrlView.layoutDictionary,self.ctrlView.dragonSmartMode?:1) children:[self dragonSmartActionsForButton:button]];
    }
    button.showsMenuAsPrimaryAction=YES;
    button.accessibilityLabel=DragonSmartLayoutModeTitle(self.ctrlView.layoutDictionary,self.ctrlView.dragonSmartMode?:1);
}
- (void)loadCustomControls {
    [self dragonCancelFloatingMovement];
    self.edgeGesture.enabled = YES;
    [self.swipeableButtons removeAllObjects];
    NSString *controlFile = [PLProfiles resolveKeyForCurrentProfile:@"defaultTouchCtrl"];
    [self.ctrlView loadControlFile:controlFile];
    self.ctrlView.frame=[self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue]?self.view.bounds:getSafeArea(self.view.frame);
    self.ctrlView.dragonSmartMode=DragonSmartInitialMode(self.ctrlView.layoutDictionary);
    self.ctrlView.dragonSmartMenuMode=65536;
    self.swipingButton=nil;

    ControlButton *menuButton;
    for (ControlButton *button in self.ctrlView.dragonControlButtons) {
        BOOL isSwipeable = [button.properties[@"isSwipeable"] boolValue];

        button.canBeHidden = YES;
        BOOL isMenuButton = NO;
        for (int i = 0; i < 4; i++) {
            int keycodeInt = [button.properties[@"keycodes"][i] intValue];
            button.canBeHidden &= keycodeInt != SPECIALBTN_TOGGLECTRL && keycodeInt != SPECIALBTN_VIRTUALMOUSE;
            if (keycodeInt == SPECIALBTN_MENU) {
                menuButton = button;
            }
        }

        if (DragonSmartEnabled(self.ctrlView.layoutDictionary) && [button.properties[@"dragonModeSelector"] boolValue]) {
            [self dragonSmartModeMenu:button];
            continue;
        }
        [button addTarget:self action:@selector(executebtn_down:) forControlEvents:UIControlEventTouchDown];
        [button addTarget:self action:@selector(executebtn_up_inside:) forControlEvents:UIControlEventTouchUpInside];
        [button addTarget:self action:@selector(executebtn_up_outside:) forControlEvents:UIControlEventTouchUpOutside];
        [button addTarget:self action:@selector(executebtn_up_outside:) forControlEvents:UIControlEventTouchCancel];

        if (isSwipeable) {
            UIPanGestureRecognizer *panRecognizerButton = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(executebtn_swipe:)];
            panRecognizerButton.delegate = self;
            [button addGestureRecognizer:panRecognizerButton];
            [self.swipeableButtons addObject:button];
        }
    }

    [self updateControlHiddenState:self.toggleHidden];

    if (menuButton) {
        NSMutableArray *items = [NSMutableArray new];
        for (int i = 0; i < self.menuArray.count; i++) {
            UIAction *item = [UIAction actionWithTitle:localize(self.menuArray[i], nil) image:nil identifier:nil
                handler:^(id action) {[self didSelectMenuItem:i];}];
            [items addObject:item];
        }
        menuButton.menu = [UIMenu menuWithTitle:@"" image:nil identifier:nil
            options:UIMenuOptionsDisplayInline children:items];
        menuButton.showsMenuAsPrimaryAction = YES;
        // Runtime menu and edge access coexist. Never disable the edge gesture here.
    }
}

- (void)dragonLayoutGamepadMonitor {
    NSString *corner = getPrefObject(@"control.dragon_gamepad_monitor_corner");
    [self.dragonGamepadMonitor layoutInBounds:self.view.bounds safeInsets:self.view.safeAreaInsets
        corner:corner sizePercent:getPrefInt(@"control.dragon_gamepad_monitor_size")
        opacityPercent:getPrefInt(@"control.dragon_gamepad_monitor_opacity")];
}
- (void)dragonRefreshMonitorVisibility {
    self.dragonMonitorEnabled=getPrefBool(@"control.dragon_gamepad_monitor");
    [self dragonLayoutPerformance];[self dragonTickGamepadMonitor];
}
- (BOOL)dragonShouldUpdateInputDisplay {
    if(!_dragonGuardEnabled && !_dragonMonitorEnabled && !_dragonPerformanceEnabled && !_dragonProfiler.running &&
       (!_dragonGamepadMonitor || _dragonGamepadMonitor.hidden))return NO;
    double now=CACurrentMediaTime();
    if(now>=_dragonNextPolicy){
        NSProcessInfo *process=NSProcessInfo.processInfo;
        int profile=_dragonProfiler.running && [_dragonProfiler.policy isEqualToString:@"abba"] ?
            DragonBlockProfile(DragonBlock(_dragonProfiler.remaining)):DragonSelectedProfile();
        _dragonHUDRate=DragonHUDRate(profile,(int)process.thermalState,process.lowPowerModeEnabled);
        if(_dragonGuardEnabled){
            DragonHeatPolicy policy=_dragonHeat;
            DragonHeatStep(&policy,1,(int)process.thermalState);
            _dragonHeat=policy;
        }
        _dragonNextPolicy=now+1;
    }
    if(_dragonGuardEnabled){
        BOOL playing=isGrabbing && self.menuView.hidden && !isControlModifiable &&
            self.view.window && !self.presentedViewController &&
            UIApplication.sharedApplication.applicationState==UIApplicationStateActive;
        int desired=playing && !(_dragonProfiler.running && [_dragonProfiler.policy isEqualToString:@"abba"])?_dragonHeat.cap:0;
        if(desired!=_dragonCurrentCap)DragonSetFrameCap(_dragonCurrentCap=desired);
    }
    if(!_dragonMonitorEnabled && (!_dragonGamepadMonitor || _dragonGamepadMonitor.hidden))return NO;
    if(now<_dragonNextHUD)return NO;
    _dragonNextHUD=_dragonHUDRate?now+1.0/_dragonHUDRate-0.001:now;
    return YES;
}
- (void)dragonTickGamepadMonitor {
    if (!self.dragonGamepadMonitor) return;
    if (!self.dragonMonitorEnabled && self.dragonGamepadMonitor.hidden) return;
    BOOL visible = self.dragonMonitorEnabled && self.view.window &&
        UIApplication.sharedApplication.applicationState == UIApplicationStateActive &&
        (!self.presentedViewController || [self.presentedViewController isKindOfClass:DragonGamepadKeyboardController.class]) &&
        self.menuView.hidden && !isControlModifiable;
    GCController *controller = visible ? [ControllerInput activeControllerForMonitoring] : nil;
    if(controller || !self.dragonGamepadMonitor.hidden)
        [self.dragonGamepadMonitor updateController:controller];
}
- (void)dragonLayoutPerformance {
    if(!self.dragonPerformanceLabel)return;
    CGRect safe=self.view.safeAreaLayoutGuide.layoutFrame;
    CGFloat w=MIN(213,MAX(1,safe.size.width-16));
    CGRect capsule=CGRectMake(CGRectGetMidX(safe)-w*.5,CGRectGetMinY(safe)+8,w,24);
    if(self.dragonMonitorEnabled && CGRectIntersectsRect(capsule,self.dragonGamepadMonitor.frame)){
        capsule.origin.y=CGRectGetMaxY(self.dragonGamepadMonitor.frame)+3;
    }
    self.dragonPerformanceLabel.frame=capsule;
    CGFloat width=MIN(332,MAX(1,safe.size.width-16));
    CGRect guide=CGRectMake(CGRectGetMidX(safe)-width*.5,CGRectGetMaxY(capsule)+4,width,28);
    if(self.dragonMonitorEnabled && CGRectIntersectsRect(guide,self.dragonGamepadMonitor.frame))
        guide.origin.y=CGRectGetMaxY(self.dragonGamepadMonitor.frame)+4;
    self.dragonGuideLabel.frame=guide;
}
- (void)dragonUpdateGuide {
    DragonProfiler *session=self.dragonProfiler;
    if(!session.guided || !session.running || !session.recording || session.remaining<=0){
        self.dragonGuideLabel.hidden=YES;
        return;
    }
    static NSArray<NSString *> *steps;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        steps=@[@"Fique parado", @"Gire a câmera sem andar",
                @"Corra por um caminho conhecido", @"Explore terreno novo",
                @"Volte pelo mesmo caminho", @"Use habilidades DBC ou jogue"];
    });
    int phase=DragonGuidePhase(session.remaining);
    self.dragonGuideLabel.text=[NSString stringWithFormat:@"  %d/6  ·  %@  ·  %d s  ",
        phase, steps[phase-1], DragonGuideSeconds(session.remaining)];
    self.dragonGuideLabel.hidden=NO;
}
- (BOOL)dragonReportActive { return self.dragonProfiler.running; }
- (NSString *)dragonReportStatus {
    if(self.dragonProfiler.running)
        return [NSString stringWithFormat:@"Teste · faltam %.0f s",ceil(self.dragonProfiler.remaining)];
    return self.dragonProfiler.status?:@"Segure A ou toque longo";
}
- (void)dragonClickFeedback {
    if(!isGrabbing)DragonPointerPulse(self.mousePointerView);
}
- (NSString *)dragonPerfResultText {return self.dragonProfiler.summary;}
- (void)dragonReportDuration:(NSUInteger)seconds {
    [self dragonStopPerformance];
    if(!self.dragonProfiler){
        self.dragonProfiler=[DragonProfiler new];
        __weak SurfaceViewController *owner=self;
        self.dragonProfiler.didFinishSaving=^{
            SurfaceViewController *controller=owner;
            if(!controller || controller.menuView.hidden)return;
            if(controller.dragonPerfPage){[controller dragonRefreshPerfPage];return;}
            NSIndexPath *path=[NSIndexPath indexPathForRow:4 inSection:0];
            [controller.menuView cellForRowAtIndexPath:path].detailTextLabel.text=[controller dragonReportStatus];
        };
    }
    _dragonNextPolicy=_dragonNextHUD=0;
    if(seconds)[self.dragonProfiler start:seconds];
    else [self.dragonProfiler finish];
    [self.menuView reloadData];
}
- (BOOL)dragonReportReady {
    return self.dragonProfiler.completedFile!=nil && self.dragonProfiler.summary.length>0;
}
- (void)dragonShowReport {
    if(self.presentedViewController || ![self dragonReportReady])return;
    UIAlertController *result=[UIAlertController alertControllerWithTitle:@"Dragon Performance"
        message:self.dragonProfiler.summary preferredStyle:UIAlertControllerStyleAlert];
    [result addAction:[UIAlertAction actionWithTitle:@"Fechar" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:result animated:YES completion:nil];
}
- (void)dragonShareReport {
    NSURL *url=self.dragonProfiler.completedFile;
    if(self.presentedViewController || !url || ![url checkResourceIsReachableAndReturnError:NULL]){
        if(!self.presentedViewController){
            UIAlertController *message=[UIAlertController alertControllerWithTitle:@"Dragon Reports"
                message:@"Ainda não há relatório disponível nesta sessão. Consulte DragonReports no app Arquivos para sessões anteriores."
                preferredStyle:UIAlertControllerStyleAlert];
            [message addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
            [self presentViewController:message animated:YES completion:nil];
        }
        return;
    }
    UIActivityViewController *sheet=[[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    sheet.popoverPresentationController.sourceView=self.menuView;
    sheet.popoverPresentationController.sourceRect=self.menuView.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)dragonStopPerformance {
    self.dragonGuideLabel.hidden=YES;
    [self.dragonProfiler pause];
    if(self.dragonPerformanceSampling)DragonPerformanceSetCounting(false);
    self.dragonPerformanceSampling=NO;self.dragonPerformanceLastSample=0;self.dragonPerformanceLabel.hidden=YES;
}
- (void)dragonRefreshPerformanceVisibility {
    _dragonNextPolicy=_dragonNextHUD=0;
    _dragonGuardEnabled=DragonThermalGuardEnabled();
    if(!_dragonGuardEnabled){
        _dragonHeat=(DragonHeatPolicy){0};
        DragonSetFrameCap(_dragonCurrentCap=0);
    }
    self.dragonPerformanceEnabled=getPrefBool(@"control.dragon_performance_monitor");
    [self dragonLayoutPerformance];[self dragonTickPerformance];
}
- (void)dragonTickPerformance {
    // No UIKit state queries or process sampling while both displays are inactive.
    if(!_dragonPerformanceEnabled && !_dragonPerformanceSampling && !_dragonProfiler.running)return;
    BOOL typing=[self.presentedViewController isKindOfClass:DragonGamepadKeyboardController.class];
    BOOL capturing=self.dragonProfiler.running;
    if((!self.dragonPerformanceEnabled && !capturing)||!self.dragonPerformanceLabel||!self.view.window||
        (capturing && (typing || !isGrabbing))||
        UIApplication.sharedApplication.applicationState!=UIApplicationStateActive||
        (self.presentedViewController&&!typing)||!self.menuView.hidden||isControlModifiable||(!isGrabbing&&!typing)){
        if(self.dragonPerformanceSampling)[self dragonStopPerformance];return;
    }
    CFTimeInterval now=CACurrentMediaTime();
    if(!self.dragonPerformanceSampling){
        self.dragonPerformanceSampling=YES;self.dragonPerformanceLastSwaps=DragonPerformanceSwapCount();
        self.dragonPerformanceLastSample=now;DragonPerformanceSetCounting(true);
        DragonTakePacedNs();
        [self.dragonProfiler resume];
        [self dragonUpdateGuide];
        self.dragonPerformanceLabel.text=@"FPS —    ·    RAM —    ·    —";self.dragonPerformanceLabel.hidden=NO;return;
    }
    CFTimeInterval elapsed=now-self.dragonPerformanceLastSample;if(elapsed<1.0)return;
    if(elapsed<DragonHUDSeconds(_dragonHUDRate,capturing))return;
    uint64_t swaps=DragonPerformanceSwapCount(),delta=swaps-self.dragonPerformanceLastSwaps;
    self.dragonPerformanceLastSwaps=swaps;self.dragonPerformanceLastSample=now;
    // A renderer without this swap path reports unavailable rather than fabricated FPS.

    task_vm_info_data_t info={0};mach_msg_type_number_t count=TASK_VM_INFO_COUNT;
    kern_return_t result=task_info(mach_task_self(),TASK_VM_INFO,(task_info_t)&info,&count);

    if(capturing){
        NSNumber *memory=result==KERN_SUCCESS && count>=TASK_VM_INFO_REV1_COUNT?@(info.phys_footprint/1048576.0):nil;
        int oldBlock=DragonBlock(_dragonProfiler.remaining);
        _dragonProfiler.capFPS=_dragonCurrentCap;
        _dragonProfiler.pacedMS=DragonTakePacedNs()/1e6;
        [self.dragonProfiler collect:elapsed memory:memory];
        // Guide and measurement use the same clock even in Economy mode.
        if(_dragonProfiler.guided)[self dragonUpdateGuide];
        if(!_dragonProfiler.running || oldBlock!=DragonBlock(_dragonProfiler.remaining))_dragonNextPolicy=_dragonNextHUD=0;
        // Decimate only the UI. Capture remains on a one-second cadence.
        if(_dragonHUDRate==15 && _dragonProfiler.running && (_dragonProfiler.samples.count%2))return;
    }
    NSString *fps=delta?[NSString stringWithFormat:@"%.0f",delta/elapsed]:@"—";
    NSString *ram=result==KERN_SUCCESS&&count>=TASK_VM_INFO_REV1_COUNT?[NSString stringWithFormat:@"%.0f MB",info.phys_footprint/1048576.0]:@"—";
    NSString *thermal=@"—";
    switch(NSProcessInfo.processInfo.thermalState){
        case NSProcessInfoThermalStateNominal:thermal=localize(@"dragon.performance.nominal",nil);break;
        case NSProcessInfoThermalStateFair:thermal=localize(@"dragon.performance.fair",nil);break;
        case NSProcessInfoThermalStateSerious:thermal=localize(@"dragon.performance.serious",nil);break;
        case NSProcessInfoThermalStateCritical:thermal=localize(@"dragon.performance.critical",nil);break;
        default:break;
    }
    if(_dragonCurrentCap)thermal=[thermal stringByAppendingFormat:@" ↓%d",_dragonCurrentCap];
    if(!capturing){
        self.dragonPerformanceLabel.text=[NSString stringWithFormat:@"  FPS %@  ·  RAM %@  ·  %@  ",fps,ram,thermal];
    }else{
        NSString *progress=self.dragonProfiler.running?[NSString stringWithFormat:@"● %.0fs",ceil(self.dragonProfiler.remaining)]:@"✓";
        self.dragonPerformanceLabel.text=[NSString stringWithFormat:@"%@  %@  ·  %@  ·  %@",progress,fps,ram,thermal];
    }
    self.dragonPerformanceLabel.accessibilityLabel=[NSString stringWithFormat:@"FPS %@, RAM %@, %@ %@",fps,ram,localize(@"dragon.performance.thermal",nil),thermal];
    self.dragonPerformanceLabel.textColor=NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious?[UIColor colorWithRed:1 green:.65 blue:.52 alpha:1]:[UIColor colorWithRed:.96 green:.88 blue:.81 alpha:1];
    self.dragonPerformanceLabel.hidden=NO;
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutDragonMenu];
    [self dragonLayoutGamepadMonitor];
    [self dragonLayoutPerformance];
}

- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator
{
    [self dragonCancelFloatingMovement];
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext>  _Nonnull context) {
        self.rootView.bounds = CGRectMake(0, 0, size.width + 30.0, size.height);

        CGRect frame = self.view.frame;
        frame.size = size;
        self.touchView.frame = frame;
        self.inputTextField.frame = CGRectMake(0, -32.0, size.width, 30.0);
        [self viewWillTransitionToSize_Navigation:frame];

        // Update custom controls button position
        self.ctrlView.frame = [self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue]?self.view.bounds:getSafeArea(self.view.frame);
        self.floatingStick.frame = getSafeArea(self.view.frame);
        [self.ctrlView.dragonControlButtons makeObjectsPerformSelector:@selector(update)];

        // Update game resolution
        [self updateSavedResolution];
        [GyroInput updateOrientation];
    } completion:^(id<UIViewControllerTransitionCoordinatorContext>  _Nonnull context) {
        virtualMouseFrame = self.mousePointerView.frame;
    }];
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
}

#pragma mark - Input: send touch utilities

- (BOOL)isTouchInactive:(UITouch *)touch {
    return touch == nil || touch.phase == UITouchPhaseEnded || touch.phase == UITouchPhaseCancelled;
}

- (void)dragonToggleGamepadKeyboard {[self dragonPresentGamepadKeyboard:NO];}
- (void)dragonOpenKeyAssignment {[self dragonPresentGamepadKeyboard:YES];}
- (void)dragonPresentGamepadKeyboard:(BOOL)assignment {
    if(isGrabbing||self.presentedViewController||self.dragonMenuOpen)return;
    [self dragonCancelFloatingMovement];
    if(self.inputTextField.isFirstResponder){[self.inputTextField resignFirstResponder];self.inputTextField.alpha=1.0f;}
    self.dragonGamepadKeyboardOpened=NO;
    DragonGamepadKeyboardController *keyboard=[DragonGamepadKeyboardController new];keyboard.assignmentOpen=assignment;keyboard.modalPresentationStyle=UIModalPresentationOverFullScreen;
    [self presentViewController:keyboard animated:NO completion:nil];
}
- (void)dragonSetSlotMode:(BOOL)enabled {
    [self.dragonSlotHint removeFromSuperview];self.dragonSlotHint=nil;
    if(!enabled||isGrabbing||self.presentedViewController||self.dragonMenuOpen)return;
    [self dragonRestoreGamepadCursor];
    NSDictionary *options=DragonReadGuiOptions();
    self.dragonSlotPitch=DragonGamepadSlotPitch(windowWidth,windowHeight,self.surfaceView.layer.contentsScale,[options[@"scale"] intValue],[options[@"unicode"] boolValue]);
    CGRect safe=self.view.safeAreaLayoutGuide.layoutFrame;CGFloat w=MAX(1,MIN(300,safe.size.width-12));
    UILabel *hint=[[UILabel alloc] initWithFrame:CGRectMake(CGRectGetMidX(safe)-w*.5,safe.origin.y+5,w,23)];
    hint.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleRightMargin|UIViewAutoresizingFlexibleBottomMargin;
    hint.backgroundColor=[UIColor colorWithRed:.13 green:.07 blue:.09 alpha:.88];hint.textColor=UIColor.whiteColor;
    hint.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];hint.textAlignment=NSTextAlignmentCenter;
    hint.adjustsFontSizeToFitWidth=YES;hint.layer.cornerRadius=7;hint.clipsToBounds=YES;hint.userInteractionEnabled=NO;
    hint.text=localize(@"dragon.r6.slots_hint",nil);self.dragonSlotHint=hint;[self.view addSubview:hint];
}
- (void)dragonStepSlotX:(int)x y:(int)y {
    if(isGrabbing||self.presentedViewController||self.dragonMenuOpen||!self.dragonSlotHint)return;
    [self dragonRestoreGamepadCursor];
    virtualMouseFrame.origin.x=clamp(virtualMouseFrame.origin.x+x*self.dragonSlotPitch,0,self.surfaceView.frame.size.width);
    virtualMouseFrame.origin.y=clamp(virtualMouseFrame.origin.y+y*self.dragonSlotPitch,0,self.surfaceView.frame.size.height);
    self.mousePointerView.frame=virtualMouseFrame;
    CGFloat scale=self.screenScale*resolutionScale;
    CallbackBridge_nativeSendCursorPos(ACTION_MOVE,virtualMouseFrame.origin.x*scale,virtualMouseFrame.origin.y*scale);
}
- (void)dragonRestoreGamepadCursor {
    if(isGrabbing||![ControllerInput activeControllerForMonitoring]||self.presentedViewController||self.dragonMenuOpen)return;
    virtualMouseEnabled=YES;
    self.mousePointerView.hidden=NO;
    [self.touchView bringSubviewToFront:self.mousePointerView];
}
- (void)sendTouchPoint:(CGPoint)location withEvent:(int)event
{
    CGFloat screenScale = self.screenScale;
    if (!isGrabbing) {
        screenScale *= resolutionScale;
        if (virtualMouseEnabled) {
            if (event == ACTION_MOVE) {
                virtualMouseFrame.origin.x += (location.x - lastVirtualMousePoint.x) * self.mouseSpeed;
                virtualMouseFrame.origin.y += (location.y - lastVirtualMousePoint.y) * self.mouseSpeed;
            } else if (event == ACTION_MOVE_MOTION) {
                event = ACTION_MOVE;
                virtualMouseFrame.origin.x += location.x * self.mouseSpeed;
                virtualMouseFrame.origin.y += location.y * self.mouseSpeed;
            }
            virtualMouseFrame.origin.x = clamp(virtualMouseFrame.origin.x, 0, self.surfaceView.frame.size.width);
            virtualMouseFrame.origin.y = clamp(virtualMouseFrame.origin.y, 0, self.surfaceView.frame.size.height);
            lastVirtualMousePoint = location;
            self.mousePointerView.frame = virtualMouseFrame;
            CallbackBridge_nativeSendCursorPos(event, virtualMouseFrame.origin.x * screenScale, virtualMouseFrame.origin.y * screenScale);
            return;
        }
        lastVirtualMousePoint = location;
    }
    CallbackBridge_nativeSendCursorPos(event, location.x * screenScale, location.y * screenScale);
}

#pragma mark - Input: on-surface functions

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    if (gestureRecognizer==self.edgeGesture || otherGestureRecognizer==self.edgeGesture) return NO;
    return YES;
}

- (void)keyboardGesture:(UIGestureRecognizer*)gestureRecognizer {
    if (gestureRecognizer.state == UIGestureRecognizerStateBegan) {
        [self dragonCancelFloatingMovement];
        if (self.inputTextField.isFirstResponder) {
            [self.inputTextField resignFirstResponder];
            self.inputTextField.alpha = 1.0f;
        } else {
            [self.inputTextField becomeFirstResponder];
            // Insert an undeletable space
            self.inputTextField.text = @" ";
        }
    }
}

- (void)sendTouchEvent:(UITouch *)touchEvent withUIEvent:(UIEvent *)uievent withEvent:(int)event
{
    CGPoint locationInView = [touchEvent locationInView:self.rootView];

    //if (touchEvent.view == self.surfaceView) {
        switch (event) {
            case ACTION_DOWN:
                self.clickRange = CGRectMake(locationInView.x - 2, locationInView.y - 2, 5, 5);
                self.shouldTriggerClick = YES;
                break;

            case ACTION_MOVE:
                if (self.shouldTriggerClick && !CGRectContainsPoint(self.clickRange, locationInView)) {
                    self.shouldTriggerClick = NO;
                }
                break;
        }

        if (touchEvent == self.hotbarTouch && self.slideableHotbar && ![self isTouchInactive:self.hotbarTouch]) {
            CGFloat screenScale = [[UIScreen mainScreen] scale];
            int slot = self.enableHotbarGestures ?
            callback_SurfaceViewController_touchHotbar(locationInView.x * screenScale, locationInView.y * screenScale) : -1;
            if (slot != -1 && currentHotbarSlot != slot && (event == ACTION_DOWN || currentHotbarSlot != -1)) {
                currentHotbarSlot = slot;
                CallbackBridge_nativeSendKey(slot, 0, 1, 0);
                CallbackBridge_nativeSendKey(slot, 0, 0, 0);
                return;
            } /* else if ((event == ACTION_MOVE || event == ACTION_UP) && slot == -1 && currentHotbarSlot != -1) {
                return;
            } */
            
            if (event == ACTION_DOWN && slot == -1) {
                currentHotbarSlot = -1;
            }
            /*
            if (currentHotbarSlot != -1) {
                return;
            }
            */
            return;
        }

        if (touchEvent == self.primaryTouch) {
            if ([self isTouchInactive:self.primaryTouch]) return; // FIXME: should be? ACTION_UP will never be sent
            if (event == ACTION_MOVE && isGrabbing) {
                event = ACTION_MOVE_MOTION;
                CGPoint prevLocationInView = [touchEvent previousLocationInView:self.rootView];
                locationInView.x -= prevLocationInView.x;
                locationInView.y -= prevLocationInView.y;
            }
            [self sendTouchPoint:locationInView withEvent:event];
        }
    //}
}

- (void)pressesBegan:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    BOOL handled = NO;

    for (UIPress *press in presses) {
        if (press.key != nil && [KeyboardInput sendKeyEvent:press.key down:YES]) {
            handled = YES;
        }
    }
    

    if (!handled) {
        [super pressesBegan:presses withEvent:event];
    }
}

- (void)pressesEnded:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    BOOL handled = NO;

    for (UIPress *press in presses) {
        if (press.key != nil && [KeyboardInput sendKeyEvent:press.key down:NO]) {
            handled = YES;
        }
    }
    

    if (!handled) {
        [super pressesEnded:presses withEvent:event];
    }
}

- (BOOL)prefersPointerLocked {
    return GCMouse.mice.count > 0 && (isGrabbing || virtualMouseEnabled);
}

- (void)registerMouseCallbacks:(GCMouse *)mouse {
    NSLog(@"Input: Got mouse %@", mouse);
    mouse.mouseInput.mouseMovedHandler = ^(GCMouseInput * _Nonnull mouse, float deltaX, float deltaY) {
        if (!self.view.window.windowScene.pointerLockState.locked) {
            return;
        }
        [self sendTouchPoint:CGPointMake(deltaX, -deltaY) withEvent:ACTION_MOVE_MOTION];
    };

    mouse.mouseInput.leftButton.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_LEFT, pressed, 0);
    };
    mouse.mouseInput.middleButton.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_MIDDLE, pressed, 0);
    };
    mouse.mouseInput.rightButton.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_RIGHT, pressed, 0);
    };
    // GLFW can handle up to 8 mouse buttons, the first 3 buttons are reserved for left,middle,right
    for (int i = 0; i < MIN(mouse.mouseInput.auxiliaryButtons.count, 5); i++) {
        mouse.mouseInput.auxiliaryButtons[i].pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
            CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_4 + i, pressed, 0);
        };
    }

    mouse.mouseInput.scroll.xAxis.valueChangedHandler = ^(GCControllerAxisInput * _Nonnull axis, float value) {
        // Workaround MC-121772 (macOS/iOS feature)
        CallbackBridge_nativeSendScroll(value, value);
    };
    mouse.mouseInput.scroll.yAxis.valueChangedHandler = ^(GCControllerAxisInput * _Nonnull axis, float value) {
        // Workaround MC-121772 (macOS/iOS feature)
        CallbackBridge_nativeSendScroll(-value, -value);
    };

    if (getPrefBool(@"control.hardware_hide")) {
        self.ctrlView.hidden = YES;
    }
}

- (void)surfaceOnClick:(UITapGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan || sender.state == UIGestureRecognizerStateEnded){
        if(self.shouldTriggerHaptic) {
            [self.lightHaptic impactOccurred];
        }
    }
    
    if (!self.shouldTriggerClick) return;

    if (sender.state == UIGestureRecognizerStateRecognized) {
        if (currentHotbarSlot == -1) {
            if (!self.enableMouseGestures) return;
            [self dragonClickFeedback];
            CallbackBridge_nativeSendMouseButton(isGrabbing == JNI_TRUE ?
                GLFW_MOUSE_BUTTON_RIGHT : GLFW_MOUSE_BUTTON_LEFT, 1, 0);
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 33 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
                CallbackBridge_nativeSendMouseButton(isGrabbing == JNI_TRUE ?
                    GLFW_MOUSE_BUTTON_RIGHT : GLFW_MOUSE_BUTTON_LEFT, 0, 0);
            });
        } else {
            CallbackBridge_nativeSendKey(currentHotbarSlot, 0, 1, 0);
            CallbackBridge_nativeSendKey(currentHotbarSlot, 0, 0, 0);
        }
    }
}

- (void)surfaceOnDoubleClick:(UITapGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan || sender.state == UIGestureRecognizerStateEnded){
        if(self.shouldTriggerHaptic) {
            [self.lightHaptic impactOccurred];
        }
    }
    
    if (sender.state == UIGestureRecognizerStateRecognized && isGrabbing) {
        CGFloat screenScale = [[UIScreen mainScreen] scale];
        CGPoint point = [sender locationInView:self.rootView];
        int hotbarSlot = self.enableHotbarGestures ?
            callback_SurfaceViewController_touchHotbar(point.x * screenScale, point.y * screenScale) : -1;
        if (hotbarSlot != -1 && currentHotbarSlot == hotbarSlot) {
            CallbackBridge_nativeSendKey(GLFW_KEY_F, 0, 1, 0);
            CallbackBridge_nativeSendKey(GLFW_KEY_F, 0, 0, 0);
        }
    }
}

- (void)surfaceOnHover:(UIGestureRecognizer *)sender {
    if (isGrabbing) return;
    
    CGPoint point = [sender locationInView:self.rootView];
    // NSLog(@"Mouse move!!");
    // NSLog(@"Mouse pos = %f, %f", point.x, point.y);
    switch (sender.state) {
        case UIGestureRecognizerStateBegan:
            [self sendTouchPoint:point withEvent:ACTION_DOWN];
            break;
        case UIGestureRecognizerStateChanged:
            [self sendTouchPoint:point withEvent:ACTION_MOVE];
            break;
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled:
            [self sendTouchPoint:point withEvent:ACTION_UP];
            break;
        default:
            // point = CGPointMake(-1, -1);
            break;
    }
}

-(void)surfaceOnLongpress:(UILongPressGestureRecognizer *)sender
{
    if (sender.state == UIGestureRecognizerStateBegan || sender.state == UIGestureRecognizerStateEnded){
        if(self.shouldTriggerHaptic) {
            [self.mediumHaptic impactOccurred];
        }
    }
    
    if (!self.slideableHotbar) {
        CGPoint location = [sender locationInView:self.rootView];
        CGFloat screenScale = UIScreen.mainScreen.scale;
        currentHotbarSlot = self.enableHotbarGestures ?
            callback_SurfaceViewController_touchHotbar(location.x * screenScale, location.y * screenScale) : -1;
    }
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.shouldTriggerClick = NO;
        if (currentHotbarSlot == -1) {

            if (self.enableMouseGestures) {
                [self dragonClickFeedback];
                CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_LEFT, 1, 0);
            }
        } else {
            CallbackBridge_nativeSendKey(GLFW_KEY_Q, 0, 1, 0);
        }
    } else if (sender.state == UIGestureRecognizerStateChanged) {
        // Nothing to do here, already handled in touchesMoved
    } else if (sender.state == UIGestureRecognizerStateCancelled
        || sender.state == UIGestureRecognizerStateFailed
            || sender.state == UIGestureRecognizerStateEnded)
    {
        if (currentHotbarSlot == -1) {
            if (self.enableMouseGestures)
                CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_LEFT, 0, 0);
        } else {
            CallbackBridge_nativeSendKey(GLFW_KEY_Q, 0, 0, 0);
        }
    }
}

- (void)surfaceOnTouchesScroll:(UIPanGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan || sender.state == UIGestureRecognizerStateEnded){
        if(self.shouldTriggerHaptic) {
            [self.lightHaptic impactOccurred];
        }
    }
    
    if (isGrabbing) return;
    if (sender.state == UIGestureRecognizerStateBegan ||
        sender.state == UIGestureRecognizerStateChanged ||
        sender.state == UIGestureRecognizerStateEnded) {
        CGPoint velocity = [sender velocityInView:self.rootView];
        if (velocity.x != 0.0f || velocity.y != 0.0f) {
            CallbackBridge_nativeSendScroll(velocity.x/self.view.frame.size.width, velocity.y/self.view.frame.size.height);
        }
    }
}

#pragma mark - Input view stuff

-(BOOL)textFieldShouldReturn:(UITextField *)textField {
    CallbackBridge_nativeSendKey(GLFW_KEY_ENTER, 0, 1, 0);
    CallbackBridge_nativeSendKey(GLFW_KEY_ENTER, 0, 0, 0);
    textField.text = @" ";
    return YES;
}

#pragma mark - On-screen button functions

- (void)executebtn:(ControlButton *)sender withAction:(int)action {
    int held = action == ACTION_DOWN;
    for (int i = 0; i < 4; i++) {
        int keycode = ((NSNumber *)sender.properties[@"keycodes"][i]).intValue;
        if (keycode < 0) {
            switch (keycode) {
                case SPECIALBTN_KEYBOARD:
                    if (held == 0) {
                        [self dragonCancelFloatingMovement];
                        if (self.inputTextField.isFirstResponder) {
                            [self.inputTextField resignFirstResponder];
                            self.inputTextField.alpha = 1.0f;
                        } else {
                            [self.inputTextField becomeFirstResponder];
                            // Insert an undeletable space
                            self.inputTextField.text = @" ";
                        }
                    }
                    break;

                case SPECIALBTN_MOUSEPRI:
                    if(held)[self dragonClickFeedback];
                    CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_LEFT, held, 0);
                    break;

                case SPECIALBTN_MOUSESEC:
                    CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_RIGHT, held, 0);
                    break;

                case SPECIALBTN_MOUSEMID:
                    CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_MIDDLE, held, 0);
                    break;

                case SPECIALBTN_TOGGLECTRL:
                    [self executebtn_special_togglebtn:held];
                    break;

                case SPECIALBTN_SCROLLDOWN:
                    if (!held) {
                        CallbackBridge_nativeSendScroll(0.0, 1.0);
                    }
                    break;

                case SPECIALBTN_SCROLLUP:
                    if (!held) {
                        CallbackBridge_nativeSendScroll(0.0, -1.0);
                    }
                    break;

                case SPECIALBTN_VIRTUALMOUSE:
                    if (!isGrabbing && !held) {
                        virtualMouseEnabled = !virtualMouseEnabled;
                        self.mousePointerView.hidden = !virtualMouseEnabled;
                        setPrefBool(@"control.virtmouse_enable", virtualMouseEnabled);
                        [self setNeedsUpdateOfPrefersPointerLocked];
                    }
                    break;

                case SPECIALBTN_MENU:
                    [self dragonCancelFloatingMovement];
                    if (!held) {
                        [self actionOpenNavigationMenu];
                    }
                    break;

                default:
                    NSLog(@"Warning: button %@ sent unknown special keycode: %d", sender.titleLabel.text, keycode);
                    break;
            }
        } else if (keycode > 0) {
            // there's no key id 0, but we accidentally used -1 as a special key id, so we had to do that
            // if (keycode == 0) { keycode = -1; }
            // at the moment, send unknown keycode does nothing, may even cause performance issue, so ignore it
            CallbackBridge_nativeSendKey(keycode, 0, held, 0);
        }
    }
}

- (void)executebtn_down:(ControlButton *)sender
{
    // Prefer an explicit HUD movement action over any in-progress floating touch.
    for (NSNumber *key in sender.properties[@"keycodes"]) {
        if (DragonIsMovementKey(key.intValue) || key.intValue == GLFW_KEY_LEFT_CONTROL) { [self dragonCancelFloatingMovement]; break; }
    }
    if(self.shouldTriggerHaptic) {
        [self.lightHaptic impactOccurred];
    }
    
    if (sender.savedBackgroundColor == nil) {
        [self executebtn:sender withAction:ACTION_DOWN];
    }
    if ([self.swipeableButtons containsObject:sender]) {
        self.swipingButton = sender;
    }
}

- (void)executebtn_swipe:(UIPanGestureRecognizer *)sender
{
    if (sender.state == UIGestureRecognizerStateCancelled || sender.state == UIGestureRecognizerStateEnded) {
        [self executebtn_up:self.swipingButton isOutside:NO];
        return;
    }
    CGPoint location = [sender locationInView:self.ctrlView];
    for (ControlButton *button in self.swipeableButtons) {
        if ((self.floatingStick || DragonSmartEnabled(self.ctrlView.layoutDictionary)) && button.hidden) continue;
        if (CGRectContainsPoint(button.frame, location) && (ControlButton *)self.swipingButton != button) {
            [self executebtn_up:self.swipingButton isOutside:NO];
            self.swipingButton = (ControlButton *)button;
            [self executebtn:self.swipingButton withAction:ACTION_DOWN];
            break;
        }
    }
}

- (void)executebtn_up:(ControlButton *)sender isOutside:(BOOL)isOutside
{
    if (self.swipingButton == sender) {
        [self executebtn:self.swipingButton withAction:ACTION_UP];
        self.swipingButton = nil;
    } else if (sender.savedBackgroundColor == nil) {
        [self executebtn:sender withAction:ACTION_UP];
        return;
    }

    if (isOutside || sender.savedBackgroundColor == nil) {
        return;
    }

    sender.isToggleOn = !sender.isToggleOn;
    if (sender.isToggleOn) {
        sender.backgroundColor = [self.view.tintColor colorWithAlphaComponent:CGColorGetAlpha(sender.savedBackgroundColor.CGColor)];
        [self executebtn:sender withAction:ACTION_DOWN];
    } else {
        sender.backgroundColor = sender.savedBackgroundColor;
        [self executebtn:sender withAction:ACTION_UP];
    }

    if(self.shouldTriggerHaptic) {
        [self.lightHaptic impactOccurred];
    }
}

- (void)executebtn_up_inside:(ControlButton *)sender {
    [self executebtn_up:sender isOutside:NO];
    if (!DragonSmartEnabled(self.ctrlView.layoutDictionary) ||
        ![DragonSmartConfig(self.ctrlView.layoutDictionary)[@"autoClose"] boolValue] ||
        ![sender isKindOfClass:ControlSubButton.class] || sender.isToggleOn ||
        [sender.properties[@"isSwipeable"] boolValue] || self.swipingButton) return;
    ControlDrawer *drawer=((ControlSubButton *)sender).parentDrawer;
    for (ControlButton *child in drawer.buttons) if (child!=sender&&(child.isTracking||child.isToggleOn)) return;
    drawer.areButtonsVisible=NO;
    [drawer restoreButtonVisibility];
}

- (void)executebtn_up_outside:(ControlButton *)sender {
    [self executebtn_up:sender isOutside:YES];
}

- (void)executebtn_special_togglebtn:(int)held {
    if (held) return;
    self.toggleHidden = !self.toggleHidden;
    [self updateControlHiddenState:self.toggleHidden];
}

#pragma mark - Input: On-screen touch events

int touchesMovedCount;
// Equals to Android ACTION_DOWN
- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event
{
    [super touchesBegan:touches withEvent:event];
    int i = 0;
    for (UITouch *touch in touches) {
        if (touch.type == UITouchTypeIndirectPointer) {
            continue; // handle this in a different place
        }
        CGPoint locationInView = [touch locationInView:self.rootView];
        CGFloat screenScale = [[UIScreen mainScreen] scale];
        currentHotbarSlot = self.enableHotbarGestures ?
            callback_SurfaceViewController_touchHotbar(locationInView.x * screenScale, locationInView.y * screenScale) : -1;
        if ([self isTouchInactive:self.hotbarTouch] && currentHotbarSlot != -1) {
            self.hotbarTouch = touch;
        }
        if ([self isTouchInactive:self.primaryTouch] && currentHotbarSlot == -1) {
            self.primaryTouch = touch;
        }
        [self sendTouchEvent:touch withUIEvent:event withEvent:ACTION_DOWN];
        break;
    }
}

// Equals to Android ACTION_MOVE
- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event
{
    [super touchesMoved:touches withEvent:event];

    for (UITouch *touch in touches) {
        if (touch.type == UITouchTypeIndirectPointer) {
            if (!isGrabbing && !virtualMouseEnabled) {
                CGPoint point = [touch locationInView:self.rootView];
                [self sendTouchPoint:point withEvent:ACTION_MOVE];
            }
            continue; // handle this in a different place
        }
        if (self.hotbarTouch != touch && [self isTouchInactive:self.primaryTouch]) {
            // Replace the inactive touch with the current active touch
            self.primaryTouch = touch;
            [self sendTouchEvent:touch withUIEvent:event withEvent:ACTION_DOWN];
        }
        [self sendTouchEvent:touch withUIEvent:event withEvent:ACTION_MOVE];
    }
}

// For ACTION_UP and ACTION_CANCEL
- (void)touchesEndedGlobal:(NSSet *)touches withEvent:(UIEvent *)event
{
    for (UITouch *touch in touches) {
        if (touch.type == UITouchTypeIndirectPointer) {
            continue; // handle this in a different place
        }
        [self sendTouchEvent:touch withUIEvent:event withEvent:ACTION_UP];
    }
}

// Equals to Android ACTION_UP
- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event
{
    [super touchesEnded:touches withEvent:event];
    [self touchesEndedGlobal:touches withEvent:event];
}

// Equals to Android ACTION_CANCEL
- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event
{
    [super touchesCancelled:touches withEvent:event];
    [self touchesEndedGlobal:touches withEvent:event];
}

+ (BOOL)isRunning {
    return [UIWindow.mainWindow.rootViewController isKindOfClass:SurfaceViewController.class];
}

+ (GameSurfaceView *)surface {
    return pojavWindow;
}

@end
