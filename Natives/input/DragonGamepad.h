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
static inline double DragonGamepadDeltaScale(double now,double last){
    if(!isfinite(now)||!isfinite(last)||last<=0||now<=last)return 0;
    return fmin(3,(now-last)*60);
}
static inline unsigned DragonGamepadHoldCount(unsigned count,int pressed){
    return pressed?count+1:count?count-1:0;
}
#endif
