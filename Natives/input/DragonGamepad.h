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
