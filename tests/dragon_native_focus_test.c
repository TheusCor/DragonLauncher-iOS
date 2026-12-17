#include "../Natives/input/DragonNativeFocusMath.h"
#include <assert.h>
#include <stdio.h>
static int near(double a,double b){return fabs(a-b)<1e-8;}
int main(void){
    // M -> Back and Z -> Shift on narrow keyboards. No horizontal fallthrough.
    assert(DragonNavigationScore(10,24,0,1,1,0)<0);
    assert(DragonNavigationScore(-10,24,0,-1,1,0)<0);
    assert(DragonNavigationScore(-60,0,0,-1,1,1)==60);
    assert(DragonNavigationScore(10,24,1,1,1,0)>0);
    assert(DragonNavigationScore(10,24,0,1,0,0)>0);
    assert(near(DragonScrollLow(44),-44));
    assert(near(DragonScrollHigh(150,300,44,20),-44));
    assert(near(DragonScrollClamp(5000,1200,300,44,80),980));
    assert(near(DragonScrollClamp(-5000,1200,300,44,80),-44));
    assert(near(DragonScrollClamp(100,1200,300,44,80),100));
    assert(DragonScrollDelta(.19,1.0/30)==0);
    assert(DragonScrollDelta(-.20,1.0/30)==0);
    assert(near(DragonScrollDelta(-1,1.0/30),24));
    assert(near(DragonScrollDelta(1,1.0/30),-24));
    assert(near(DragonScrollDelta(.6,1.0/30),-6));
    assert(near(DragonScrollDelta(-1,1),720*.067));
    assert(near(DragonScrollDelta(-1,1.0/60)*2,DragonScrollDelta(-1,1.0/30)));
    assert(DragonFocusScore(0,-40,1,1)<0);
    assert(DragonFocusScore(0,40,1,1)<DragonFocusScore(80,20,1,1));
    assert(DragonFocusScore(-20,0,0,-1)>0);
    assert(DragonFocusAnchorScore(0,10)<DragonFocusAnchorScore(60,10));
    puts("Native scroll bounds, analog response and directional focus math passed");
    return 0;
}
