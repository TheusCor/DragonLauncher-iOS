#pragma once
#include <stdbool.h>
#include <math.h>
#include "../glfw_keycodes.h"
enum { DragonLayerLB=1, DragonLayerRB=2, DragonLayerBoth=3 };
// Distinct from this fork's GLFW_KEY_UNKNOWN (0) and the touch HUD's keyboard code.
enum { DragonGamepadKeyboard=-1000, DragonGamepadSlots=-1001 };
typedef struct { unsigned held,used; double pressedAt[2]; } DragonLayerState;
static inline void DragonLayerReset(DragonLayerState *s){*s=(DragonLayerState){0};}
static inline unsigned DragonLayerShoulder(int button){
    return button==GLFW_GAMEPAD_BUTTON_LEFT_BUMPER?DragonLayerLB:button==GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER?DragonLayerRB:0;
}
static inline bool DragonLayerSupports(int button){
    return (button>=GLFW_GAMEPAD_BUTTON_A&&button<=GLFW_GAMEPAD_BUTTON_Y)||
        (button>=GLFW_GAMEPAD_BUTTON_LEFT_THUMB&&button<=GLFW_GAMEPAD_BUTTON_DPAD_LEFT)||
        button==GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER||button==GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER;
}
static inline void DragonLayerPress(DragonLayerState *s,unsigned bit,double now){
    if((bit!=DragonLayerLB&&bit!=DragonLayerRB)||(s->held&bit))return;
    s->held|=bit;s->used&=~bit;s->pressedAt[bit==DragonLayerRB]=now;
    if(s->held==DragonLayerBoth)s->used|=DragonLayerBoth;
}
static inline bool DragonLayerRelease(DragonLayerState *s,unsigned bit,double now){
    if((bit!=DragonLayerLB&&bit!=DragonLayerRB)||!(s->held&bit))return false;
    double duration=now-s->pressedAt[bit==DragonLayerRB];
    bool tap=!(s->used&bit)&&isfinite(duration)&&duration>=0&&duration<=.32;
    s->held&=~bit;s->used&=~bit;return tap;
}
static inline unsigned DragonLayerTarget(DragonLayerState *s){
    unsigned layer=s->held;s->used|=layer;return layer;
}
// A present override may explicitly disable an action with GLFW_KEY_UNKNOWN (0).
// Only an absent override inherits the base key.
static inline int DragonLayerResolve(int base,bool hasAssignment,int assigned){return hasAssignment?assigned:base;}

// Supported held modifiers for one manually triggered compound action.
static inline bool DragonLayerModifierValid(int key){
    return key==GLFW_KEY_LEFT_CONTROL||key==GLFW_KEY_RIGHT_CONTROL||
        key==GLFW_KEY_LEFT_SHIFT||key==GLFW_KEY_RIGHT_SHIFT||
        key==GLFW_KEY_LEFT_ALT||key==GLFW_KEY_RIGHT_ALT;
}

// The sole permitted cross-context retention is a deliberately held
// keyboard action opening a Java GUI; native menus and suspension always cancel.
static inline bool DragonLayerMayRetain(int from,int to,bool requested,bool physicalHeld,int key){
    return from==1&&to==2&&requested&&physicalHeld&&key>0&&key<=GLFW_KEY_LAST&&!DragonLayerModifierValid(key);
}
static inline bool DragonLayerPrefixValid(int key){return key>=GLFW_KEY_SPACE&&key<=GLFW_KEY_LAST;}
static inline unsigned DragonLayerRetainedCount(unsigned oldCount,unsigned wanted){
    return oldCount<wanted?oldCount:wanted;
}
