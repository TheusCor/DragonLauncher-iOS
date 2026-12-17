#ifndef DRAGON_GAMEPAD_H
#define DRAGON_GAMEPAD_H
#include "DragonMovement.h"
#define DRAGON_GAMEPAD_DEADZONE .18
static inline uint8_t DragonGamepadMovement(double x,double y){
    return DragonMovementMask(x,-y,1,DRAGON_GAMEPAD_DEADZONE);
}
static inline double DragonGamepadLookGain(double x,double y){
    if(!isfinite(x)||!isfinite(y))return 0;
    double m=hypot(x,y);
    if(m<=DRAGON_GAMEPAD_DEADZONE)return 0;
    double t=(fmin(m,1)-DRAGON_GAMEPAD_DEADZONE)/(1-DRAGON_GAMEPAD_DEADZONE);
    return t*t;
}
// Preserve full-stick speed; allow finer crafting-slot placement at low deflection.
static inline double DragonGamepadMenuGain(double x,double y){
    double gain=DragonGamepadLookGain(x,y);return gain*sqrt(gain);
}
// Cap the length of the displacement, including square-gate diagonals.
static inline double DragonMenuDirectionScale(double x,double y){
    double magnitude=hypot(x,y);
    return !isfinite(magnitude)?0:1.0/fmax(1.0,magnitude);
}

typedef struct {
    int direction;
    double next;
} DragonMenuScroll;

// One event per flick. A held stick repeats faster near full travel.
// The lower release threshold filters noise around the activation point.
static inline int DragonMenuScrollStep(DragonMenuScroll *state,double axis,double now){
    if(!isfinite(axis)||!isfinite(now)||fabs(axis)<=.40){
        *state=(DragonMenuScroll){0};
        return 0;
    }
    int direction=axis>0?1:-1;
    if(state->direction!=direction){
        *state=(DragonMenuScroll){0};
        if(fabs(axis)<=.55)return 0;
        state->direction=direction;
        state->next=now+.30;
        return direction;
    }
    if(now<state->next)return 0;
    double strength=fmin(1.0,fmax(0.0,(fabs(axis)-.55)/.45));
    state->next=now+.20-.11*strength;
    return direction;
}
// Approximate vanilla 18-GUI-unit slot pitch in surface points. No slot detection.
static inline double DragonGamepadSlotPitch(int width,int height,double pixelScale,int requested,int unicode){
    if(width<=0||height<=0||!isfinite(pixelScale)||pixelScale<=0)return 18;
    int factor=1,limit=requested>0?requested:1000;
    while(factor<limit&&width/(factor+1)>=320&&height/(factor+1)>=240)factor++;
    if(unicode&&factor>1&&(factor&1))factor--;
    return fmax(6,fmin(64,18.0*factor/pixelScale));
}
static inline double DragonGamepadDeltaScale(double now,double last){
    if(!isfinite(now)||!isfinite(last)||last<=0||now<=last)return 0;
    return fmin(3,(now-last)*60);
}
static inline unsigned DragonGamepadHoldCount(unsigned count,int pressed){
    return pressed?count+1:count?count-1:0;
}
#endif
