#import "ControllerInput.h"
#import "../LauncherPreferences.h"
#import "../PLProfiles.h"
#import "../SurfaceViewController.h"
#import "../utils.h"
#include "../glfw_keycodes.h"
#include "DragonGamepad.h"
#include "DragonMenuChord.h"
#include "DragonPerfMenu.h"
#include "DragonGamepadLayers.h"
#import "DragonModBindings.h"

// Main-queue gamepad state, separate from touch HUD and keyboard state.
static GCController *activeController;
static NSArray *gameMap,*menuMap;
static BOOL layersEnabled;
static NSDictionary *resolvedLayers;
static NSDictionary *guideLayerMetadata;
static NSMutableSet<NSNumber *> *menuHoldButtons;
static NSMutableDictionary<NSNumber *,NSNumber *> *pendingLeadActions;
static NSString *loadedMapFile;
static DragonLayerState layerState;
static unsigned menuKeyboardShoulders,menuKeyboardConsumed;
static NSMutableDictionary<NSNumber *,NSNumber *> *buttonBindings,*keyCounts;
static NSMutableDictionary<NSNumber *,NSArray<NSNumber *> *> *buttonModifiers;
static NSDictionary *resolvedModifiers;
static NSDictionary *baseModifiersGame,*baseModifiersMenu;
static NSDictionary *baseMetadataGame,*baseMetadataMenu;
static NSMutableSet<NSNumber *> *physicalDown;
static uint8_t movementMask;
static BOOL shiftToggle,needsNeutral;
static int inputContext;
static CFTimeInterval lastFrameTime;
static DragonMenuScroll menuScroll;
static BOOL trainingMode,slotMode;
static int slotDirection=-1;
static CFTimeInterval slotRepeatAt;
static BOOL homeShortcutEnabled, centerChordEnabled, gameSurfaceVisible;
static DragonMenuChord centerChord;
static DragonPerfHold perfHold;
static GCControllerButtonInput *claimedHome;
static NSInteger previousHomeGestureState;

// Single source of truth for the actual Java-menu key overrides and the visual guide.
static int DragonMenuKey(int button,int key){
        // Java GUIs vary: keyboard selection is opt-in; analog cursor and RT click remain available.
        if(getPrefBool(@"control.dragon_java_menu_selection")){
            switch(button){
                case GLFW_GAMEPAD_BUTTON_DPAD_UP:key=GLFW_KEY_DPAD_UP;break;
                case GLFW_GAMEPAD_BUTTON_DPAD_DOWN:key=GLFW_KEY_DPAD_DOWN;break;
                case GLFW_GAMEPAD_BUTTON_DPAD_LEFT:key=GLFW_KEY_DPAD_LEFT;break;
                case GLFW_GAMEPAD_BUTTON_DPAD_RIGHT:key=GLFW_KEY_DPAD_RIGHT;break;
                case GLFW_GAMEPAD_BUTTON_A:key=GLFW_KEY_ENTER;break;
                case GLFW_GAMEPAD_BUTTON_B:key=GLFW_KEY_ESCAPE;break;
                case GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER:key=SPECIALBTN_MOUSEPRI;break;
                case GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER:key=SPECIALBTN_MOUSESEC;break;
                default:break;
            }
        }
        if(trainingMode){
            switch(button){
                case GLFW_GAMEPAD_BUTTON_DPAD_UP:key=GLFW_KEY_W;break;
                case GLFW_GAMEPAD_BUTTON_DPAD_DOWN:key=GLFW_KEY_S;break;
                case GLFW_GAMEPAD_BUTTON_DPAD_LEFT:key=GLFW_KEY_A;break;
                case GLFW_GAMEPAD_BUTTON_DPAD_RIGHT:key=GLFW_KEY_D;break;
                case GLFW_GAMEPAD_BUTTON_A:case GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER:key=SPECIALBTN_MOUSEPRI;break;
                case GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER:key=SPECIALBTN_MOUSESEC;break;
                case GLFW_GAMEPAD_BUTTON_B:key=GLFW_KEY_ESCAPE;break;
                default:break;
            }
        }
    // Otherwise unassigned menu L3 can toggle the temporary slot mode.
    if(!trainingMode&&button==GLFW_GAMEPAD_BUTTON_LEFT_THUMB&&key==GLFW_KEY_UNKNOWN)key=DragonGamepadSlots;
    return key;
}
static BOOL DragonExplicitNone(NSDictionary *metadata){return [metadata[@"dragonNone"] boolValue]||[metadata[@"dragonUnavailable"] boolValue];}
static NSArray *DragonResolveBase(NSArray *source,NSArray *catalog,NSDictionary **modOut,NSDictionary **metaOut){
    NSMutableArray *rows=[NSMutableArray new];NSMutableDictionary *mods=[NSMutableDictionary new],*meta=[NSMutableDictionary new];
    for(id raw in source){if(![raw isKindOfClass:NSDictionary.class])continue;NSMutableDictionary *entry=[raw mutableCopy];NSNumber *button=entry[@"gamepad_button"];if(![button isKindOfClass:NSNumber.class])continue;
        [mods removeObjectForKey:button];[meta removeObjectForKey:button];
        if([entry[@"dragonSync"] boolValue]){NSDictionary *binding=DragonResolveBindingEntry(catalog,entry[@"action"]);NSNumber *key=binding[@"code"];entry[@"keycode"]=key?:@0;
            if(!key.intValue)entry[@"dragonUnavailable"]=@YES;else if([binding[@"modifiers"] count])mods[button]=binding[@"modifiers"];
        }else if([entry[@"modifiers"] isKindOfClass:NSArray.class]){NSMutableArray *valid=[NSMutableArray new];for(NSNumber *m in entry[@"modifiers"])if([m isKindOfClass:NSNumber.class]&&DragonLayerModifierValid(m.intValue)&&m.intValue!=[entry[@"keycode"] intValue]&&![valid containsObject:m])[valid addObject:m];if(valid.count)mods[button]=valid;}
        if([entry[@"dragonNone"] boolValue])entry[@"keycode"]=@0;
        if(entry[@"action"]||entry[@"customName"]||DragonExplicitNone(entry))meta[button]=entry.copy;
        [rows addObject:entry];
    }*modOut=mods;*metaOut=meta;return rows;
}
static BOOL DragonSlotDirection(int button){return button==GLFW_GAMEPAD_BUTTON_DPAD_UP||button==GLFW_GAMEPAD_BUTTON_DPAD_DOWN||button==GLFW_GAMEPAD_BUTTON_DPAD_LEFT||button==GLFW_GAMEPAD_BUTTON_DPAD_RIGHT;}

@implementation ControllerInput

+ (GCControllerButtonInput *)homeButtonForController:(GCController *)controller {
    if (@available(iOS 14.0, tvOS 14.0, *)) {
        return controller.physicalInputProfile.buttons[GCInputButtonHome] ?: controller.extendedGamepad.buttonHome;
    }
    return nil;
}
+ (void)suspendHomeCapture {
    if (@available(iOS 14.0, tvOS 14.0, *)) {
        if (claimedHome) claimedHome.preferredSystemGestureState=(GCSystemGestureState)previousHomeGestureState;
    }
    claimedHome=nil;
}
+ (void)refreshHomeCapture:(BOOL)allowed {
    GCControllerButtonInput *home=allowed&&homeShortcutEnabled?[self homeButtonForController:activeController]:nil;
    if(home==claimedHome)return;
    [self suspendHomeCapture];
    if (@available(iOS 14.0, tvOS 14.0, *)) {
        if(home){
            previousHomeGestureState=home.preferredSystemGestureState;
            home.preferredSystemGestureState=GCSystemGestureStateDisabled;
            claimedHome=home;
            NSLog(@"[DragonGamepad] Home requested: preferred=%ld systemBound=%d",(long)home.preferredSystemGestureState,home.boundToSystemGesture);
        }
    }
}
+ (void)setGameSurfaceVisible:(BOOL)visible {
    gameSurfaceVisible=visible;
    if(!visible)[self suspendHomeCapture];
}
+ (void)reloadMenuPreferences {
    BOOL home=getPrefBool(@"control.dragon_gamepad_home_menu");
    BOOL chord=getPrefBool(@"control.dragon_gamepad_menu_chord");
    if(home!=homeShortcutEnabled||chord!=centerChordEnabled){
        [self reset];
        homeShortcutEnabled=home;centerChordEnabled=chord;
        GCExtendedGamepad *pad=activeController.extendedGamepad;
        centerChord.held=(pad.buttonOptions.pressed?DragonCenterView:0)|(pad.buttonMenu.pressed?DragonCenterMenu:0);
        DragonMenuChordCancel(&centerChord);
    }
    if(!homeShortcutEnabled)[self suspendHomeCapture];
}
+ (void)toggleNativeMenu {
    UIViewController *root=UIWindow.mainWindow.rootViewController;
    if(!gameSurfaceVisible||UIApplication.sharedApplication.applicationState!=UIApplicationStateActive||
       ![root isKindOfClass:SurfaceViewController.class]||root.presentedViewController)return;
    [(SurfaceViewController *)root dragonToggleGamepadMenu];
}

+ (GCController *)activeControllerForMonitoring {
    return activeController;
}

+ (void)initKeycodeTable {
    NSString *file=[PLProfiles resolveKeyForCurrentProfile:@"defaultGamepadCtrl"];
    if(![file isKindOfClass:NSString.class]||!file.length)file=@"default.json";
    NSString *folder=[NSString stringWithFormat:@"%s/controlmap/gamepads",getenv("AME_HOME")];
    NSDictionary *json=parseJSONFromFile([folder stringByAppendingPathComponent:file.lastPathComponent]);
    if(![json isKindOfClass:NSDictionary.class]||![json[@"mGameMappingList"] isKindOfClass:NSArray.class]||![json[@"mMenuMappingList"] isKindOfClass:NSArray.class]){
        file=@"default.json";json=parseJSONFromFile([folder stringByAppendingPathComponent:file]);
    }
    loadedMapFile=file.lastPathComponent;
    if(![json isKindOfClass:NSDictionary.class])json=@{};
    gameMap=[json[@"mGameMappingList"] isKindOfClass:NSArray.class]?json[@"mGameMappingList"]:@[];
    menuMap=[json[@"mMenuMappingList"] isKindOfClass:NSArray.class]?json[@"mMenuMappingList"]:@[];
    layersEnabled=[json[@"dragonLayersEnabled"] isKindOfClass:NSNumber.class]&&[json[@"dragonLayersEnabled"] boolValue];
    NSMutableDictionary *resolved=[NSMutableDictionary new],*modifiers=[NSMutableDictionary new],*metadata=[NSMutableDictionary new];
    NSDictionary *layers=[json[@"dragonLayers"] isKindOfClass:NSDictionary.class]?json[@"dragonLayers"]:@{};
    NSArray *catalog=DragonReadModBindings();
    NSDictionary *gm=nil,*mm=nil,*gmeta=nil,*mmeta=nil;
    gameMap=DragonResolveBase(gameMap,catalog,&gm,&gmeta);menuMap=DragonResolveBase(menuMap,catalog,&mm,&mmeta);
    baseModifiersGame=gm;baseModifiersMenu=mm;baseMetadataGame=gmeta;baseMetadataMenu=mmeta;
    for(unsigned layer=1;layersEnabled&&layer<=3;layer++){
        NSString *layerID=[NSString stringWithFormat:@"%u",layer];
        NSDictionary *map=[layers[layerID] isKindOfClass:NSDictionary.class]?layers[layerID]:@{};
        NSMutableDictionary *entries=[NSMutableDictionary new],*layerModifiers=[NSMutableDictionary new],*layerMetadata=[NSMutableDictionary new];
        for(int button=0;button<=GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER;button++){
            if(!DragonLayerSupports(button))continue;
            id entry=map[[@(button) stringValue]];
            if(![entry isKindOfClass:NSDictionary.class])continue;
            NSNumber *key=nil;
            BOOL disabled=[entry[@"disabled"] isKindOfClass:NSNumber.class]&&[entry[@"disabled"] boolValue];
            if(disabled)key=@(GLFW_KEY_UNKNOWN);
            else if([entry[@"action"] isKindOfClass:NSString.class]&&[entry[@"action"] length])
                key=DragonResolveModBinding(catalog,entry[@"action"]);
            else if([entry[@"keycode"] isKindOfClass:NSNumber.class])key=entry[@"keycode"];
            BOOL sync=[entry[@"dragonSync"] boolValue];
            BOOL unavailable=sync&&!disabled&&!key.intValue;
            if(unavailable){key=@(GLFW_KEY_UNKNOWN);}
            if(!key&&[entry[@"label"] isEqual:@"dragon.dbc.waypoint"]){disabled=YES;key=@(GLFW_KEY_UNKNOWN);}
            int k=key.intValue;
            if(disabled||unavailable||(k>0&&k<=GLFW_KEY_LAST)||k==SPECIALBTN_MOUSEPRI||k==SPECIALBTN_MOUSESEC||k==SPECIALBTN_MOUSEMID||k==SPECIALBTN_SCROLLUP||k==SPECIALBTN_SCROLLDOWN||k==-GLFW_KEY_LEFT_SHIFT){
                entries[@(button)]=@(k);
                NSMutableArray *valid=[NSMutableArray new];
                NSArray *requested=sync?DragonResolveBindingEntry(catalog,entry[@"action"])[@"modifiers"]:entry[@"modifiers"];
                if(k!=-GLFW_KEY_LEFT_SHIFT&&[requested isKindOfClass:NSArray.class]){
                    for(id m in requested){
                        if([m isKindOfClass:NSNumber.class]&&DragonLayerModifierValid([m intValue])&&[m intValue]!=k&&![valid containsObject:m])[valid addObject:m];
                        if(valid.count==3)break;
                    }
                }
                if(!disabled&&k!=-GLFW_KEY_LEFT_SHIFT&&[entry[@"prefixKeys"] isKindOfClass:NSArray.class]){
                    for(id m in entry[@"prefixKeys"]){
                        if(valid.count>=3)break;
                        if([m isKindOfClass:NSNumber.class]&&DragonLayerPrefixValid([m intValue])&&[m intValue]!=k&&![valid containsObject:m])[valid addObject:m];
                    }
                }
                if(valid.count&&!disabled&&!unavailable)layerModifiers[@(button)]=valid.copy;
            }
            // Keep presentation metadata and explicit transition policy next to the resolved mapping.
            NSMutableDictionary *info=[NSMutableDictionary new];
            if([entry[@"action"] isKindOfClass:NSString.class])info[@"action"]=entry[@"action"];
            if([entry[@"label"] isKindOfClass:NSString.class])info[@"label"]=entry[@"label"];
            if(disabled)info[@"disabled"]=@YES;
            if(unavailable)info[@"unresolved"]=@YES;
            if([entry[@"customName"] isKindOfClass:NSString.class])info[@"customName"]=entry[@"customName"];
            if([entry[@"autoName"] isKindOfClass:NSString.class])info[@"autoName"]=entry[@"autoName"];
            // R2 already used this exact preset label. Recognize that saved map
            // without modifying it; a newly edited binding drops the old label.
            BOOL extras=[info[@"label"] isEqual:@"dragon.dbc.extras"]&&layerModifiers[@(button)]!=nil;
            BOOL retain=([entry[@"holdAcrossMenu"] isKindOfClass:NSNumber.class]&&[entry[@"holdAcrossMenu"] boolValue])||
                [info[@"label"] isEqual:@"dragon.dbc.actions"]||extras;
            if(retain&&k>0&&k<=GLFW_KEY_LAST&&!DragonLayerModifierValid(k)&&(!layerModifiers[@(button)]||extras))info[@"holdAcrossMenu"]=@YES;
            if(extras)info[@"lead"]=@YES;
            if(layersEnabled&&([info[@"label"] isEqual:@"dragon.dbc.actions"]||[info[@"label"] isEqual:@"dragon.dbc.extras"]||[info[@"label"] isEqual:@"dragon.dbc.sagas"]||[info[@"label"] isEqual:@"dragon.dbc.waypoint"]))
                NSLog(@"[DragonGamepad] DBC binding: %@ key=%d prefix=%@ hold=%d disabled=%d",info[@"label"],k,layerModifiers[@(button)]?:@[],[info[@"holdAcrossMenu"] boolValue],disabled);
            layerMetadata[@(button)]=info.copy;
        }
        resolved[@(layer)]=entries;modifiers[@(layer)]=layerModifiers;metadata[@(layer)]=layerMetadata;
    }
    resolvedLayers=resolved;resolvedModifiers=modifiers;guideLayerMetadata=metadata;DragonLayerReset(&layerState);
}
+ (NSArray *)dragonMappingForGameplay:(BOOL)gameplay {return [(gameplay?gameMap:menuMap) copy]?:@[];}
+ (BOOL)dragonLayersEnabled{return layersEnabled;}
+ (NSString *)dragonLoadedMapName{return loadedMapFile?:@"default.json";}
+ (NSDictionary *)dragonGuideBindingForButton:(NSInteger)button page:(NSInteger)page {
    BOOL gameplay=page!=4;NSNumber *b=@(button);int key=GLFW_KEY_UNKNOWN;
    for(id entry in [self dragonMappingForGameplay:gameplay]){
        if([entry isKindOfClass:NSDictionary.class]&&[entry[@"gamepad_button"] isKindOfClass:NSNumber.class]&&[entry[@"keycode"] isKindOfClass:NSNumber.class]&&[entry[@"gamepad_button"] isEqual:b])
            key=[entry[@"keycode"] intValue];
    }
    NSMutableDictionary *info=[NSMutableDictionary new];
    NSDictionary *base=(gameplay?baseMetadataGame:baseMetadataMenu)[b];if(base[@"action"])info[@"action"]=base[@"action"];if(base[@"customName"])info[@"customName"]=base[@"customName"];if(base[@"autoName"])info[@"autoName"]=base[@"autoName"];if(DragonExplicitNone(base))info[@"disabled"]=@YES;if([base[@"dragonUnavailable"] boolValue])info[@"unresolved"]=@YES;
    NSArray *baseMods=(gameplay?baseModifiersGame:baseModifiersMenu)[b];if(baseMods)info[@"modifiers"]=baseMods;
    if(gameplay&&page>=1&&page<=3&&layersEnabled&&DragonLayerSupports((int)button)){
        NSNumber *assigned=resolvedLayers[@(page)][b];
        NSDictionary *metadata=guideLayerMetadata[@(page)][b];
        if(assigned){
            key=DragonLayerResolve(key,true,assigned.intValue);[info removeAllObjects];info[@"override"]=@YES;
            if(metadata[@"customName"])info[@"customName"]=metadata[@"customName"];if(metadata[@"autoName"])info[@"autoName"]=metadata[@"autoName"];if([metadata[@"unresolved"] boolValue])info[@"unresolved"]=@YES;
            if(metadata[@"action"])info[@"action"]=metadata[@"action"];
            if(metadata[@"label"])info[@"label"]=metadata[@"label"];
            info[@"modifiers"]=resolvedModifiers[@(page)][b]?:@[];
            if([metadata[@"holdAcrossMenu"] boolValue])info[@"holdAcrossMenu"]=@YES;
            if([metadata[@"disabled"] boolValue])info[@"disabled"]=@YES;
        }else{
            info[@"inherited"]=@YES;
            if(metadata)info[@"unresolved"]=@YES;
        }
    }
    if(!gameplay)key=DragonMenuKey((int)button,key);
    if(!gameplay&&DragonExplicitNone(base))key=GLFW_KEY_UNKNOWN;
    if(!gameplay&&key==DragonGamepadKeyboard)info[@"system"]=@"keyboard";
    if(!gameplay&&key==DragonGamepadSlots)info[@"system"]=@"slots";
    if(button==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu"))info[@"system"]=@"guide";
    if(gameplay&&layersEnabled&&DragonLayerShoulder((int)button))info[@"system"]=@"shoulder";
    info[@"keycode"]=@(key);
    return info.copy;
}
+ (BOOL)dragonTrainingMode{return trainingMode;}
+ (void)dragonSetTrainingMode:(BOOL)enabled{[self reset];trainingMode=enabled;}
+ (int)keyForButton:(int)code {
    int key=GLFW_KEY_UNKNOWN;
    for(id entry in (inputContext==1?gameMap:menuMap)){
        if(![entry isKindOfClass:NSDictionary.class]||![entry[@"gamepad_button"] isKindOfClass:NSNumber.class]||![entry[@"keycode"] isKindOfClass:NSNumber.class])continue;
        if([entry[@"gamepad_button"] intValue]==code)key=[entry[@"keycode"] intValue];
    }
    return key;
}
+ (void)emitKey:(int)key pressed:(BOOL)pressed {
    // The game's bridge tracks keyboard transitions as well; explicit masks
    // accompany our own held modifiers without changing touch ownership.
    int mods=0;
    if([keyCounts[@(GLFW_KEY_LEFT_CONTROL)] unsignedIntValue]||[keyCounts[@(GLFW_KEY_RIGHT_CONTROL)] unsignedIntValue])mods|=GLFW_MOD_CONTROL;
    if([keyCounts[@(GLFW_KEY_LEFT_SHIFT)] unsignedIntValue]||[keyCounts[@(GLFW_KEY_RIGHT_SHIFT)] unsignedIntValue])mods|=GLFW_MOD_SHIFT;
    if([keyCounts[@(GLFW_KEY_LEFT_ALT)] unsignedIntValue]||[keyCounts[@(GLFW_KEY_RIGHT_ALT)] unsignedIntValue])mods|=GLFW_MOD_ALT;
    switch(key){
        case SPECIALBTN_MOUSEPRI: {
            CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_LEFT,pressed,mods);
            if(pressed && inputContext==2){
                UIViewController *root=UIWindow.mainWindow.rootViewController;
                if([root isKindOfClass:SurfaceViewController.class])[(SurfaceViewController *)root dragonClickFeedback];
            }
            break;
        }
        case SPECIALBTN_MOUSEMID: CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_MIDDLE,pressed,mods);break;
        case SPECIALBTN_MOUSESEC: CallbackBridge_nativeSendMouseButton(GLFW_MOUSE_BUTTON_RIGHT,pressed,mods);break;
        case SPECIALBTN_SCROLLUP: if(pressed)CallbackBridge_nativeSendScroll(0,1);break;
        case SPECIALBTN_SCROLLDOWN: if(pressed)CallbackBridge_nativeSendScroll(0,-1);break;
        default: if(key>0&&key<=GLFW_KEY_LAST)CallbackBridge_nativeSendKey(key,0,pressed,DragonLayerModifierValid(key)?0:mods);break;
    }
}
+ (void)holdKey:(int)key pressed:(BOOL)pressed {
    if(key==GLFW_KEY_UNKNOWN)return;
    if(key==SPECIALBTN_SCROLLUP||key==SPECIALBTN_SCROLLDOWN){if(pressed)[self emitKey:key pressed:YES];return;}
    if(!(key>0&&key<=GLFW_KEY_LAST)&&key!=SPECIALBTN_MOUSEPRI&&key!=SPECIALBTN_MOUSESEC&&key!=SPECIALBTN_MOUSEMID)return;
    NSNumber *k=@(key);unsigned count=[keyCounts[k] unsignedIntValue];
    unsigned next=DragonGamepadHoldCount(count,pressed);
    if(next)keyCounts[k]=@(next);else [keyCounts removeObjectForKey:k];
    if(!count&&next)[self emitKey:key pressed:YES];
    if(count&&!next)[self emitKey:key pressed:NO];
}
+ (void)updateMovement:(uint8_t)mask {
    const int keys[]={GLFW_KEY_W,GLFW_KEY_A,GLFW_KEY_S,GLFW_KEY_D};
    const uint8_t bits[]={DragonW,DragonA,DragonS,DragonD};
    for(int i=0;i<4;i++)if((movementMask&bits[i])&&!(mask&bits[i]))[self holdKey:keys[i] pressed:NO];
    for(int i=0;i<4;i++)if(!(movementMask&bits[i])&&(mask&bits[i]))[self holdKey:keys[i] pressed:YES];
    movementMask=mask;
}
+ (BOOL)isShiftHeld {
    return [keyCounts[@(GLFW_KEY_LEFT_SHIFT)] unsignedIntValue] > 0;
}
+ (void)stepSlot:(int)button {
    UIViewController *root=UIWindow.mainWindow.rootViewController;if(![root isKindOfClass:SurfaceViewController.class])return;
    int dx=button==GLFW_GAMEPAD_BUTTON_DPAD_RIGHT?1:button==GLFW_GAMEPAD_BUTTON_DPAD_LEFT?-1:0;
    int dy=button==GLFW_GAMEPAD_BUTTON_DPAD_DOWN?1:button==GLFW_GAMEPAD_BUTTON_DPAD_UP?-1:0;
    [(SurfaceViewController *)root dragonStepSlotX:dx y:dy];
}
+ (void)resetForContext:(int)next {
    perfHold.pending=false;
    if(slotMode){UIViewController *root=UIWindow.mainWindow.rootViewController;if([root isKindOfClass:SurfaceViewController.class])[(SurfaceViewController *)root dragonSetSlotMode:NO];}
    slotMode=NO;slotDirection=-1;slotRepeatAt=0;
    NSMutableDictionary *keep=[NSMutableDictionary new],*counts=[NSMutableDictionary new],*keepModifiers=[NSMutableDictionary new];
    // Only a marked, already-emitted keyboard action survives gameplay -> Java GUI.
    for(NSNumber *button in menuHoldButtons){
        NSNumber *binding=buttonBindings[button];
        if(DragonLayerMayRetain(inputContext,next,YES,[physicalDown containsObject:button],binding.intValue)&&
           !pendingLeadActions[button]&&[keyCounts[binding] unsignedIntValue]){
            keep[button]=binding;counts[binding]=@([counts[binding] unsignedIntValue]+1);
            NSArray *prefix=buttonModifiers[button];
            if(prefix.count){
                keepModifiers[button]=prefix;
                for(NSNumber *key in prefix)counts[key]=@([counts[key] unsignedIntValue]+1);
            }
        }
    }
    // Release action keys before modifiers, even during interruption. Never
    // re-press a retained key: its original press remains in the Java game.
    NSArray *keys=keyCounts.allKeys;
    NSMutableSet *prefixes=[NSMutableSet new];
    for(NSArray *held in buttonModifiers.allValues)[prefixes addObjectsFromArray:held];
    for(NSNumber *key in keys)if(!DragonLayerModifierValid(key.intValue)&&![prefixes containsObject:key]){
        unsigned retained=DragonLayerRetainedCount([keyCounts[key] unsignedIntValue],[counts[key] unsignedIntValue]);
        if(retained)keyCounts[key]=@(retained);
        else {[keyCounts removeObjectForKey:key];[self emitKey:key.intValue pressed:NO];}
    }
    for(NSNumber *key in keys)if(DragonLayerModifierValid(key.intValue)||[prefixes containsObject:key]){
        unsigned retained=DragonLayerRetainedCount([keyCounts[key] unsignedIntValue],[counts[key] unsignedIntValue]);
        if(retained)keyCounts[key]=@(retained);else {[keyCounts removeObjectForKey:key];[self emitKey:key.intValue pressed:NO];}
    }
    if(keep.count)NSLog(@"[DragonGamepad] Retained held Java menu binding(s): %@",keep);
    [buttonBindings removeAllObjects];[buttonBindings addEntriesFromDictionary:keep];[buttonModifiers removeAllObjects];[buttonModifiers addEntriesFromDictionary:keepModifiers];
    [menuHoldButtons removeAllObjects];[menuHoldButtons addObjectsFromArray:keep.allKeys];
    [pendingLeadActions removeAllObjects];
    movementMask=0;shiftToggle=NO;needsNeutral=YES;lastFrameTime=0;menuScroll=(DragonMenuScroll){0};inputContext=next;
    DragonLayerReset(&layerState);
    menuKeyboardShoulders=0;menuKeyboardConsumed=0;
    DragonMenuChordCancel(&centerChord);
    // Keep physicalDown until release: a key held across contexts must not trigger a different binding.
}
+ (void)reset {[self resetForContext:0];}
+ (BOOL)syncContext {
    UIViewController *root=UIWindow.mainWindow.rootViewController;
    BOOL ready=activeController&&gameSurfaceVisible&&UIApplication.sharedApplication.applicationState==UIApplicationStateActive&&
        [root isKindOfClass:SurfaceViewController.class]&&!root.presentedViewController;
    SurfaceViewController *surface=ready?(SurfaceViewController *)root:nil;
    BOOL nativeMenu=surface&&(surface.dragonMenuOpen||(surface.menuView&&!surface.menuView.hidden));
    int context=ready?(nativeMenu?3:(isGrabbing?1:2)):0;
    [self refreshHomeCapture:ready];
    if(context!=inputContext){
        BOOL returning=inputContext==0&&context!=0;
        BOOL refreshBindings=context==1&&(inputContext==2||inputContext==0)&&!menuHoldButtons.count;
        [self resetForContext:context];
        if(refreshBindings)[self initKeycodeTable];
        // Releases can occur while iOS owns the foreground. Reconcile the
        // center buttons from physical state instead of retaining stale latches.
        if(returning){
            GCExtendedGamepad *pad=activeController.extendedGamepad;
            centerChord.held=(pad.buttonOptions.pressed?DragonCenterView:0)|(pad.buttonMenu.pressed?DragonCenterMenu:0);
            DragonMenuChordCancel(&centerChord);
            if(!pad.buttonOptions.pressed)[physicalDown removeObject:@(GLFW_GAMEPAD_BUTTON_BACK)];
            if(!pad.buttonMenu.pressed)[physicalDown removeObject:@(GLFW_GAMEPAD_BUTTON_START)];
            if(![self homeButtonForController:activeController].pressed)[physicalDown removeObject:@(GLFW_GAMEPAD_BUTTON_GUIDE)];
        }
    }
    if(context==1)trainingMode=NO;
    return context!=0;
}
+ (void)resolvePerfHold:(BOOL)release {
    if(!perfHold.pending)return;
    SurfaceViewController *vc=inputContext==3?(id)UIWindow.mainWindow.rootViewController:nil;
    switch(DragonPerfAdvance(&perfHold,[vc dragonPerfFocused],release,CACurrentMediaTime())){
        case DragonPerfOpen:[vc dragonOpenPerfPage:1];break;
        case DragonPerfToggle:[vc dragonActivateGamepadMenuSelection];break;
        case DragonPerfIgnore:break;
    }
}
+ (void)sendKeyEvent:(int)controllerKeycode pressed:(BOOL)pressed {
    BOOL ready=[self syncContext];NSNumber *code=@(controllerKeycode);
    if(pressed){
        if([physicalDown containsObject:code])return;
        [physicalDown addObject:code];if(!ready)return;
        if(controllerKeycode==GLFW_GAMEPAD_BUTTON_GUIDE&&homeShortcutEnabled){
            NSLog(@"[DragonGamepad] Home press received by app");
            [self toggleNativeMenu];return;
        }
        if(inputContext==3){
            SurfaceViewController *vc=(id)UIWindow.mainWindow.rootViewController;
            if(controllerKeycode!=GLFW_GAMEPAD_BUTTON_A)perfHold.pending=false;
            if(controllerKeycode==GLFW_GAMEPAD_BUTTON_DPAD_UP)[vc dragonMoveGamepadMenuSelection:-1];
            else if(controllerKeycode==GLFW_GAMEPAD_BUTTON_DPAD_DOWN)[vc dragonMoveGamepadMenuSelection:1];
            else if(controllerKeycode==GLFW_GAMEPAD_BUTTON_A){
                if([vc dragonPerfFocused])DragonPerfBegin(&perfHold,CACurrentMediaTime());
                else [vc dragonActivateGamepadMenuSelection];
            }else if(controllerKeycode==GLFW_GAMEPAD_BUTTON_X && (vc.dragonPerfPage || [vc dragonPerfFocused])){
                [vc dragonOpenPerfPage:2];
            }else if(controllerKeycode==GLFW_GAMEPAD_BUTTON_B&&vc.dragonMenuOpen){
                if(vc.dragonPerfPage)[vc dragonPerfBack];
                else [self toggleNativeMenu];
            }
            return;
        }
        if(inputContext==2&&layersEnabled){
            unsigned shoulder=DragonLayerShoulder(controllerKeycode);
            if(shoulder){
                menuKeyboardShoulders|=shoulder;
                menuKeyboardConsumed&=~shoulder;
                if(menuKeyboardShoulders==DragonLayerBoth)menuKeyboardConsumed|=DragonLayerBoth;
                return; // Do not send either shoulder to Java while a capture may be waiting.
            }
            if(controllerKeycode==GLFW_GAMEPAD_BUTTON_Y&&menuKeyboardShoulders==DragonLayerBoth){
                menuKeyboardConsumed|=DragonLayerBoth;
                [self reset];[(SurfaceViewController *)UIWindow.mainWindow.rootViewController dragonOpenKeyAssignment];return;
            }
        }
        if(inputContext==1&&layersEnabled){
            unsigned shoulder=DragonLayerShoulder(controllerKeycode);
            if(shoulder){DragonLayerPress(&layerState,shoulder,CACurrentMediaTime());return;}
        }
        int key=[self keyForButton:controllerKeycode];NSArray<NSNumber *> *modifiers=(inputContext==1?baseModifiersGame:baseModifiersMenu)[code];BOOL keepInMenu=NO,lead=NO;
        if(inputContext==2&&DragonExplicitNone(baseMetadataMenu[code]))return;
        if(inputContext==1&&layersEnabled){
            unsigned layer=DragonLayerTarget(&layerState);
            if(layer&&DragonLayerSupports(controllerKeycode)){
                NSNumber *assigned=resolvedLayers[@(layer)][code];
                key=DragonLayerResolve(key,assigned!=nil,assigned.intValue);
                if(assigned){modifiers=resolvedModifiers[@(layer)][code];NSDictionary *metadata=guideLayerMetadata[@(layer)][code];
                    keepInMenu=[metadata[@"holdAcrossMenu"] boolValue];lead=[metadata[@"lead"] boolValue];}

            }
        }
        if(inputContext==2)key=DragonMenuKey(controllerKeycode,key);
        if(inputContext==2&&!trainingMode&&key==DragonGamepadSlots){
            slotMode=!slotMode;slotDirection=-1;slotRepeatAt=0;
            [(SurfaceViewController *)UIWindow.mainWindow.rootViewController dragonSetSlotMode:slotMode];return;
        }
        if(inputContext==2&&slotMode&&DragonSlotDirection(controllerKeycode)){
            slotDirection=controllerKeycode;slotRepeatAt=CACurrentMediaTime()+.38;[self stepSlot:controllerKeycode];return;
        }
        if(inputContext==2&&slotMode&&controllerKeycode==GLFW_GAMEPAD_BUTTON_A)key=SPECIALBTN_MOUSEPRI;
        if(inputContext==2&&key==DragonGamepadKeyboard){
            [self reset];[(SurfaceViewController *)UIWindow.mainWindow.rootViewController dragonToggleGamepadKeyboard];return;
        }
        if(key==GLFW_KEY_UNKNOWN)return;
        buttonBindings[code]=@(key);
        if(keepInMenu)[menuHoldButtons addObject:code];
        if(modifiers.count){buttonModifiers[code]=modifiers;for(NSNumber *m in modifiers)[self holdKey:m.intValue pressed:YES];}
        // Extra inventory uses a held secondary-function key. Give the legacy
        // client a tick to observe it before the inventory key is pressed.
        if(lead&&modifiers.count)pendingLeadActions[code]=@(CACurrentMediaTime()+.075);
        else if(key!=-GLFW_KEY_LEFT_SHIFT)[self holdKey:key pressed:YES];
    }else{
        [physicalDown removeObject:code];
        if(inputContext==3){
            if(controllerKeycode==GLFW_GAMEPAD_BUTTON_A)[self resolvePerfHold:YES];
            return;
        }
        if(controllerKeycode==slotDirection){slotDirection=-1;slotRepeatAt=0;}
        unsigned shoulder=DragonLayerShoulder(controllerKeycode);
        if(inputContext==2&&layersEnabled&&shoulder&&(menuKeyboardShoulders&shoulder)){
            BOOL consumed=(menuKeyboardConsumed&shoulder)!=0;
            menuKeyboardShoulders&=~shoulder;menuKeyboardConsumed&=~shoulder;
            // Single menu shoulder preserves its tap action. R3 remains the held Shift.
            if(!consumed&&!DragonExplicitNone(baseMetadataMenu[code])){
                int key=DragonMenuKey(controllerKeycode,[self keyForButton:controllerKeycode]);
                NSArray *mods=baseModifiersMenu[code];
                if(key==DragonGamepadKeyboard){[self reset];[(SurfaceViewController *)UIWindow.mainWindow.rootViewController dragonToggleGamepadKeyboard];}
                else if(key==-GLFW_KEY_LEFT_SHIFT){shiftToggle=!shiftToggle;[self holdKey:GLFW_KEY_LEFT_SHIFT pressed:shiftToggle];}
                else if(key!=GLFW_KEY_UNKNOWN){for(NSNumber *m in mods)[self holdKey:m.intValue pressed:YES];[self holdKey:key pressed:YES];[self holdKey:key pressed:NO];for(NSNumber *m in mods.reverseObjectEnumerator)[self holdKey:m.intValue pressed:NO];}
            }return;
        }
        if(inputContext==1&&layersEnabled&&shoulder){
            if(DragonLayerRelease(&layerState,shoulder,CACurrentMediaTime())){
                int key=[self keyForButton:controllerKeycode];
                if(key==-GLFW_KEY_LEFT_SHIFT){shiftToggle=!shiftToggle;[self holdKey:GLFW_KEY_LEFT_SHIFT pressed:shiftToggle];}
                else {NSArray *mods=baseModifiersGame[code];if(key!=GLFW_KEY_UNKNOWN){for(NSNumber *m in mods)[self holdKey:m.intValue pressed:YES];[self holdKey:key pressed:YES];[self holdKey:key pressed:NO];for(NSNumber *m in mods.reverseObjectEnumerator)[self holdKey:m.intValue pressed:NO];}}
            }
            return;
        }
        NSNumber *binding=buttonBindings[code];
        if(!binding)return;[buttonBindings removeObjectForKey:code];
        int key=binding.intValue;BOOL pending=pendingLeadActions[code]!=nil;
        [pendingLeadActions removeObjectForKey:code];[menuHoldButtons removeObject:code];
        if(!pending){
            if(key==-GLFW_KEY_LEFT_SHIFT){shiftToggle=!shiftToggle;[self holdKey:GLFW_KEY_LEFT_SHIFT pressed:shiftToggle];}
            else [self holdKey:key pressed:NO];
        }
        NSArray *modifiers=buttonModifiers[code];[buttonModifiers removeObjectForKey:code];
        for(NSNumber *m in modifiers.reverseObjectEnumerator)[self holdKey:m.intValue pressed:NO];
    }
}
+ (void)applyCenterActions:(DragonCenterActions)actions {
    if(actions.toggle){
        NSLog(@"[DragonGamepad] View+Menu shortcut received");
        if(homeShortcutEnabled&&getPrefBool(@"control.dragon_gamepad_quick_guide")){
            SurfaceViewController *surface=(id)UIWindow.mainWindow.rootViewController;
            [surface dragonOpenQuickGuide];
        }else [self toggleNativeMenu];
        return;
    }
    const unsigned bits[]={DragonCenterView,DragonCenterMenu};
    const int codes[]={GLFW_GAMEPAD_BUTTON_BACK,GLFW_GAMEPAD_BUTTON_START};
    for(int i=0;i<2;i++)if(actions.press&bits[i])[self sendKeyEvent:codes[i] pressed:YES];
    for(int i=0;i<2;i++)if(actions.release&bits[i])[self sendKeyEvent:codes[i] pressed:NO];
}
+ (void)sendCenterEvent:(unsigned)bit pressed:(BOOL)pressed {
    if(!centerChordEnabled){
        [self sendKeyEvent:bit==DragonCenterView?GLFW_GAMEPAD_BUTTON_BACK:GLFW_GAMEPAD_BUTTON_START pressed:pressed];return;
    }
    BOOL ready=[self syncContext];
    if(!ready){
        DragonMenuChordObserveInactive(&centerChord,bit,pressed);
    }else{
        [self applyCenterActions:DragonMenuChordEvent(&centerChord,bit,pressed,CACurrentMediaTime())];
    }
    // A context reset may have consumed the release in the chord state.
    // Clear the physical latch regardless; keyCounts were released by reset.
    if(!pressed)[physicalDown removeObject:@(bit==DragonCenterView?GLFW_GAMEPAD_BUTTON_BACK:GLFW_GAMEPAD_BUTTON_START)];
}
+ (void)registerControllerCallbacks:(GCController *)controller {
    GCExtendedGamepad *gamepad=controller.extendedGamepad;
    if(!gamepad||activeController==controller||activeController)return;
    activeController=controller;controller.handlerQueue=dispatch_get_main_queue();
    buttonBindings=[NSMutableDictionary new];buttonModifiers=[NSMutableDictionary new];keyCounts=[NSMutableDictionary new];physicalDown=[NSMutableSet new];menuHoldButtons=[NSMutableSet new];pendingLeadActions=[NSMutableDictionary new];
    [self initKeycodeTable];[self reset];
    centerChord=(DragonMenuChord){0};
    [self reloadMenuPreferences];
    centerChord.held=(gamepad.buttonOptions.pressed?DragonCenterView:0)|(gamepad.buttonMenu.pressed?DragonCenterMenu:0);
    DragonMenuChordCancel(&centerChord);
    GCControllerButtonInput *home=[self homeButtonForController:controller];
    if(home.pressed)[physicalDown addObject:@(GLFW_GAMEPAD_BUTTON_GUIDE)];
    __weak GCController *weakController=controller;
    NSLog(@"[DragonGamepad] Connected: %@",controller.vendorName?:@"Extended gamepad");
    gamepad.leftShoulder.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_LEFT_BUMPER pressed:pressed];
    };
    gamepad.rightShoulder.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER pressed:pressed];
    };

    gamepad.leftTrigger.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER pressed:pressed];
    };
    gamepad.rightTrigger.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER pressed:pressed];
    };
    gamepad.buttonOptions.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendCenterEvent:DragonCenterView pressed:pressed];
    };
    gamepad.buttonMenu.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendCenterEvent:DragonCenterMenu pressed:pressed];
    };
    home.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_GUIDE pressed:pressed];
    };

    gamepad.buttonA.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_A pressed:pressed];
    };
    gamepad.buttonB.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_B pressed:pressed];
    };
    gamepad.buttonX.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_X pressed:pressed];
    };
    gamepad.buttonY.pressedChangedHandler = ^(GCControllerButtonInput *button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_Y pressed:pressed];
    };

    gamepad.dpad.up.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_DPAD_UP pressed:pressed];
    };
    gamepad.dpad.down.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_DPAD_DOWN pressed:pressed];
    };
    gamepad.dpad.left.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_DPAD_LEFT pressed:pressed];
    };
    gamepad.dpad.right.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_DPAD_RIGHT pressed:pressed];
    };


    gamepad.leftThumbstickButton.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_LEFT_THUMB pressed:pressed];
    };
    gamepad.rightThumbstickButton.pressedChangedHandler = ^(GCControllerButtonInput * _Nonnull button, float value, BOOL pressed) {
        if(weakController&&weakController==activeController)[self sendKeyEvent:GLFW_GAMEPAD_BUTTON_RIGHT_THUMB pressed:pressed];
    };
}
+ (void)tick {
    if(![self syncContext])return;
    if(centerChordEnabled)[self applyCenterActions:DragonMenuChordTick(&centerChord,CACurrentMediaTime())];
    if(inputContext==3 && perfHold.pending)[self resolvePerfHold:NO];
    if(inputContext!=1&&inputContext!=2)return;
    if(inputContext==1&&pendingLeadActions.count){
        CFTimeInterval now=CACurrentMediaTime();
        for(NSNumber *button in pendingLeadActions.allKeys){
            if(now<[pendingLeadActions[button] doubleValue])continue;
            [pendingLeadActions removeObjectForKey:button];
            if([physicalDown containsObject:button]&&buttonBindings[button])[self holdKey:[buttonBindings[button] intValue] pressed:YES];
            if(!isGrabbing)break;
        }
        // Pressing the inventory key may itself open a menu.
        if(![self syncContext]||inputContext==3)return;
    }
    if(inputContext==2)[(SurfaceViewController *)UIWindow.mainWindow.rootViewController dragonRestoreGamepadCursor];
    if(inputContext==2&&slotMode&&slotDirection>=0&&[physicalDown containsObject:@(slotDirection)]&&CACurrentMediaTime()>=slotRepeatAt){
        slotRepeatAt=CACurrentMediaTime()+.14;[self stepSlot:slotDirection];
    }
    GCExtendedGamepad *pad=activeController.extendedGamepad;if(!pad)return;
    float lx=pad.leftThumbstick.xAxis.value,ly=pad.leftThumbstick.yAxis.value;
    float rx=pad.rightThumbstick.xAxis.value,ry=pad.rightThumbstick.yAxis.value;
    CFTimeInterval now=CACurrentMediaTime();
    double scale=DragonGamepadDeltaScale(now,lastFrameTime);lastFrameTime=now;
    if(needsNeutral){
        if(hypot(lx,ly)<=DRAGON_GAMEPAD_DEADZONE&&hypot(rx,ry)<=DRAGON_GAMEPAD_DEADZONE)needsNeutral=NO;
        else return;
    }
    [self updateMovement:inputContext==1?DragonGamepadMovement(lx,ly):0];
    if(inputContext==2){
        int scroll=DragonMenuScrollStep(&menuScroll,ry,now);
        if(scroll)CallbackBridge_nativeSendScroll(0,scroll);
    }
    double x=inputContext==1?rx:lx,y=inputContext==1?ry:ly;
    double gain=inputContext==2?DragonGamepadMenuGain(x,y):DragonGamepadLookGain(x,y);
    if(gain>0&&scale>0){
        SurfaceViewController *vc=(id)UIWindow.mainWindow.rootViewController;
        if(inputContext==2)gain*=DragonMenuDirectionScale(x,y);
        // Slot mode retains analog fine adjustment for small Java controls.
        if(inputContext==2&&slotMode)gain*=.30+.45*fmin(1.0,hypot(x,y));
        [vc sendTouchPoint:CGPointMake(x*gain*18*scale,-y*gain*18*scale) withEvent:ACTION_MOVE_MOTION];
    }
}
+ (void)unregisterControllerCallbacks:(GCController *)controller {
    if(controller!=activeController)return;
    [self suspendHomeCapture];
    [self reset];[physicalDown removeAllObjects];centerChord=(DragonMenuChord){0};
    GCExtendedGamepad *gamepad=controller.extendedGamepad;
    gamepad.leftShoulder.pressedChangedHandler = nil;
    gamepad.rightShoulder.pressedChangedHandler = nil;
    gamepad.leftTrigger.pressedChangedHandler = nil;
    gamepad.rightTrigger.pressedChangedHandler = nil;
    gamepad.buttonOptions.pressedChangedHandler = nil;
    gamepad.buttonMenu.pressedChangedHandler = nil;
    GCControllerButtonInput *home=[self homeButtonForController:controller];
    home.pressedChangedHandler = nil;
    gamepad.buttonA.pressedChangedHandler = nil;
    gamepad.buttonB.pressedChangedHandler = nil;
    gamepad.buttonX.pressedChangedHandler = nil;
    gamepad.buttonY.pressedChangedHandler = nil;
    gamepad.dpad.up.pressedChangedHandler = nil;
    gamepad.dpad.down.pressedChangedHandler = nil;
    gamepad.dpad.left.pressedChangedHandler = nil;
    gamepad.dpad.right.pressedChangedHandler = nil;
    gamepad.leftThumbstick.valueChangedHandler = nil;
    gamepad.rightThumbstick.valueChangedHandler = nil;
    gamepad.leftThumbstickButton.pressedChangedHandler = nil;
    gamepad.rightThumbstickButton.pressedChangedHandler = nil;
    activeController=nil;trainingMode=NO;
    for(GCController *candidate in GCController.controllers)if(candidate!=controller&&candidate.extendedGamepad){[self registerControllerCallbacks:candidate];break;}
}

@end
