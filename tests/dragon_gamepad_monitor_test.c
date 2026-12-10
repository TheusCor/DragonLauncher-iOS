#include "../Natives/input/DragonGamepadMonitorMath.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    assert(DragonMonitorAxis(-1)==-100&&DragonMonitorAxis(.5)==50&&DragonMonitorAxis(NAN)==0);
    assert(DragonMonitorAxis(2)==100&&DragonMonitorTrigger(-1)==0&&DragonMonitorTrigger(.75)==75&&DragonMonitorTrigger(INFINITY)==0);
    DragonMonitorRect tr=DragonMonitorFrame(852,393,0,59,21,59,32,0);
    assert(fabs(tr.w-272.64)<.001&&fabs(tr.x+tr.w-785)<.001&&tr.y==8);
    DragonMonitorRect bl=DragonMonitorFrame(852,393,0,59,21,59,32,3);
    assert(bl.x==67&&fabs(bl.y+bl.h-364)<.001);
    DragonMonitorRect small=DragonMonitorFrame(100,80,15,15,15,15,45,0);
    assert(small.w<=54&&small.h<=34&&small.x>=23&&small.y>=23);
    puts("Dragon Gamepad monitor axes, pressure and safe-area geometry passed");return 0;
}
