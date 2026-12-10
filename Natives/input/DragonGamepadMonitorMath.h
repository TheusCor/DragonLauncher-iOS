#ifndef DRAGON_GAMEPAD_MONITOR_MATH_H
#define DRAGON_GAMEPAD_MONITOR_MATH_H
#include <math.h>
#include <stdint.h>
typedef struct { double x,y,w,h; } DragonMonitorRect;
static inline double DragonMonitorClamp(double x,double lo,double hi) {
    return !isfinite(x)?lo:fmin(hi,fmax(lo,x));
}
static inline int DragonMonitorAxis(float x) {
    return (int)lround(DragonMonitorClamp(isfinite(x)?x:0,-1,1)*100);
}
static inline int DragonMonitorTrigger(float x) {
    return (int)lround(DragonMonitorClamp(x,0,1)*100);
}
static inline DragonMonitorRect DragonMonitorFrame(double width,double height,double top,double left,double bottom,double right,int percent,int corner) {
    double aw=fmax(0,width-left-right-16), ah=fmax(0,height-top-bottom-16);
    double w=fmin(width*DragonMonitorClamp(percent,20,45)/100,fmin(aw,ah*180/110));
    double h=w*110/180;
    return (DragonMonitorRect){(corner&1)?left+8:width-right-8-w,(corner&2)?height-bottom-8-h:top+8,w,h};
}
#endif
