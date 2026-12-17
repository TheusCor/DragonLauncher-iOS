#pragma once
#include <math.h>
// Shared by the native UIKit navigator and host regression tests.
static inline double DragonScrollLow(double top){return -top;}
static inline double DragonScrollHigh(double content,double viewport,double top,double bottom){
    return fmax(-top,content-viewport+bottom);
}
static inline double DragonScrollClamp(double value,double content,double viewport,double top,double bottom){
    return fmax(DragonScrollLow(top),fmin(DragonScrollHigh(content,viewport,top,bottom),value));
}
static inline double DragonScrollDelta(double axis,double seconds){
    double magnitude=fmin(1.0,fabs(axis));
    if(magnitude<=.20||seconds<=0)return 0;
    double scaled=(magnitude-.20)/.80;
    // 720 points/second maximum, fine control near the deadzone.
    return -copysign(720.0*scaled*scaled*fmin(seconds,.067),axis);
}
static inline double DragonFocusScore(double dx,double dy,int vertical,int sign){
    double along=(vertical?dy:dx)*sign,across=fabs(vertical?dx:dy);
    if(along<4)return -1;
    return along+across*2.4;
}
// Each keyboard row has its own stack. Wide keys on nearby rows must
// never outrank the adjacent key or steal focus at a horizontal edge.
static inline double DragonNavigationScore(double dx,double dy,int vertical,int sign,int keyboard,int sameRow){
    if(keyboard && !vertical && !sameRow)return -1;
    return DragonFocusScore(dx,dy,vertical,sign);
}
static inline double DragonFocusAnchorScore(double dx,double dy){
    return fabs(dy)+fabs(dx)*.65;
}
