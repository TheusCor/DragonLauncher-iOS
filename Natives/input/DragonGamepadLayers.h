#pragma once
#include <stdbool.h>
#include <math.h>
#include "../glfw_keycodes.h"
enum { DragonLayerLB=1, DragonLayerRB=2, DragonLayerBoth=3 };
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
static inline int DragonLayerResolve(int base,int assigned){return assigned!=0?assigned:base;}

// Supported held modifiers for one manually triggered compound action.
static inline bool DragonLayerModifierValid(int key){
    return key==GLFW_KEY_LEFT_CONTROL||key==GLFW_KEY_RIGHT_CONTROL||
        key==GLFW_KEY_LEFT_SHIFT||key==GLFW_KEY_RIGHT_SHIFT||
        key==GLFW_KEY_LEFT_ALT||key==GLFW_KEY_RIGHT_ALT;
}
