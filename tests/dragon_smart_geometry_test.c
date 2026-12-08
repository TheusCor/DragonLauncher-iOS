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
    assert(DragonSmartModeVisible(0,0,65536)&&DragonSmartModeVisible(7,0,65536));
    assert(DragonSmartModeIDValid(1)&&DragonSmartModeIDValid(32768)&&!DragonSmartModeIDValid(0)&&!DragonSmartModeIDValid(3)&&!DragonSmartModeIDValid(65536));
    assert(DragonSmartNextUniversalMode(0)==1&&DragonSmartNextUniversalMode(1)==2&&DragonSmartNextUniversalMode(65535)==0);
    assert(DragonSmartScope(0)==1&&DragonSmartScope(2)==2&&DragonSmartScope(3)==3);
    assert(DragonSmartContext(1,2,0,0)==2&&DragonSmartContext(1,2,0,1)==0);
    assert(DragonSmartContext(3,3,1,0)==1&&DragonSmartContext(3,3,2,0)==2);
    assert(DragonSmartPosition(.5,100)==50&&DragonSmartPosition(2,100)==100&&DragonSmartPosition(.5,-10)==0);
    assert(DragonSmartPickerCategory(0,1)==1&&DragonSmartPickerCategory(0,0)==2);
    assert(DragonSmartPickerCategory(1,0)==3&&DragonSmartPickerCategory(1,1)==3);
    assert(DragonSmartBulkSelected(1,0,0)&&!DragonSmartBulkSelected(0,0,1));
    assert(DragonSmartBulkSelected(0,1,1)&&!DragonSmartBulkSelected(1,1,0));
    puts("Smart HUD geometry, masks, context, positions and picker rules passed");
}
