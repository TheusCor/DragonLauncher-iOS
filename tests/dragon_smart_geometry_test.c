#include "../Natives/customcontrols/DragonSmartGeometry.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    DragonSmartRect zones[]={{0,0,240,65},{680,0,120,120},{780,125,20,190},{260,345,280,55}};
    DragonSmartRect a,b;
    assert(DragonSmartPlace((DragonSmartRect){710,20,45,45},800,400,zones,4,&a));
    assert(DragonSmartFits(a,800,400,zones,4,4));
    DragonSmartRect obstacle={0,0,800,400};
    assert(!DragonSmartPlace((DragonSmartRect){10,10,45,45},800,400,&obstacle,1,&b));
    assert(!DragonSmartPlace((DragonSmartRect){0,0,801,40},800,400,NULL,0,&b));
    assert(DragonSmartPlace((DragonSmartRect){500,210,50,50},800,400,zones,4,&b));
    assert(b.x==500&&b.y==210);
    assert(DragonSmartModeVisible(5,0,1)&&DragonSmartModeVisible(5,0,4));
    assert(!DragonSmartModeVisible(5,0,2)&&DragonSmartModeVisible(5,1,2));
    assert(DragonSmartModeVisible(8,0,8)&&!DragonSmartModeVisible(7,0,8));
    assert(DragonSmartModeVisible(32768,0,32768)&&DragonSmartModeVisible(0,1,32768));
    assert(!DragonSmartModeVisible(0,0,8));
    assert(DragonSmartCustomModeValid(8)&&DragonSmartCustomModeValid(32768));
    assert(!DragonSmartCustomModeValid(7)&&!DragonSmartCustomModeValid(12)&&!DragonSmartCustomModeValid(65536));
    assert(DragonSmartNextMode(7)==8&&DragonSmartNextMode(15)==16&&DragonSmartNextMode(65535)==0);
    puts("Smart HUD geometry and legacy/custom mode masks passed");
}
