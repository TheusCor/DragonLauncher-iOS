#include "../Natives/customcontrols/DragonStudioGeometry.h"
#include <assert.h>
#include <stdio.h>
static int near(double a,double b){return fabs(a-b)<1e-7;}
int main(void){
    DragonStudioFit f=DragonStudioFitRect(852,393,160,60,420,260);
    assert(near(f.width,420)); assert(near(f.height,393*f.scale));
    assert(near(f.x,160)); assert(near(f.y+f.height/2,190));
    double px=690,py=240;
    assert(near((f.x+px*f.scale-f.x)/f.scale,px));
    assert(near((f.y+py*f.scale-f.y)/f.scale,py));
    f=DragonStudioFitRect(852,393,0,0,800,160);
    assert(near(f.height,160)); assert(f.width<=800);
    f=DragonStudioFitRect(852,393,0,0,1200,700);assert(near(f.scale,1));
    f=DragonStudioFitRect(0,393,0,0,400,200);assert(near(f.scale,1)&&near(f.width,0));
    f=DragonStudioFitRect(852,393,0,0,-1,200);assert(near(f.width,0));
    // Small successive translations must accumulate from the original position, not the rounded frame.
    assert(near(DragonStudioDragAxis(32+1,800,40,0),33));
    assert(near(DragonStudioDragAxis(32+7,800,40,1),32));
    assert(near(DragonStudioDragAxis(32+9,800,40,1),48));
    assert(near(DragonStudioDragAxis(-5,800,40,0),0));
    assert(near(DragonStudioDragAxis(799,800,40,1),760));
    assert(near(DragonStudioDragAxis(40,20,50,0),0));
    assert(DragonStudioDrawerChildVisible(1,1,1));
    assert(!DragonStudioDrawerChildVisible(1,0,1));
    assert(!DragonStudioDrawerChildVisible(0,1,1));
    assert(!DragonStudioDrawerChildVisible(1,1,0));
    assert(near(DragonStudioAspectHeight(73,38,146,393,0),76));
    assert(near(DragonStudioAspectHeight(73,38,73,393,0),38));
    assert(near(DragonStudioAspectHeight(50,50,86,393,1),86));
    assert(near(DragonStudioAspectHeight(50,100,150,200,0),200));
    puts("Dragon HUD Studio geometry: fit, free/snap movement, bounds, drawer visibility and live aspect ratio passed");
}
