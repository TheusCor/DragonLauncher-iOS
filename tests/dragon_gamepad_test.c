#include "../Natives/input/DragonGamepad.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    assert(DragonGamepadMovement(0,1)==DragonW);
    assert(DragonGamepadMovement(1,0)==DragonD);
    assert(DragonGamepadMovement(-1,0)==DragonA);
    assert(DragonGamepadMovement(0,-1)==DragonS);
    assert(DragonGamepadMovement(.7,.7)==(DragonW|DragonD));
    assert(DragonGamepadMovement(-.7,-.7)==(DragonS|DragonA));
    assert(DragonGamepadMovement(.03,.03)==0&&DragonGamepadMovement(NAN,0)==0);
    assert(DragonGamepadLookGain(.1,0)==0&&DragonGamepadLookGain(1,0)==1);
    assert(DragonGamepadLookGain(.5,0)>0&&DragonGamepadLookGain(.5,0)<1);
    assert(DragonGamepadMenuGain(.1,0)==0&&DragonGamepadMenuGain(1,0)==1);
    assert(DragonGamepadMenuGain(.5,0)>0&&DragonGamepadMenuGain(.5,0)<DragonGamepadLookGain(.5,0));
    assert(DragonGamepadSlotPitch(1920,1080,2,0,0)==36);
    assert(DragonGamepadSlotPitch(1920,1080,2,2,0)==18);
    assert(DragonGamepadSlotPitch(1440,720,2,3,1)==18);
    assert(DragonGamepadSlotPitch(0,0,0,0,0)==18);
    assert(DragonGamepadDeltaScale(100,1)==3&&DragonGamepadDeltaScale(1,0)==0);
    assert(DragonGamepadDeltaScale(1.0166666667,1)>.99&&DragonGamepadDeltaScale(1.0166666667,1)<1.01);
    unsigned n=DragonGamepadHoldCount(0,1);n=DragonGamepadHoldCount(n,1);assert(n==2);
    n=DragonGamepadHoldCount(n,0);assert(n==1);n=DragonGamepadHoldCount(n,0);assert(n==0);
    assert(DragonGamepadHoldCount(0,0)==0);
    puts("Dragon Gamepad movement, deadzone, look, timing and held-key math passed");
    return 0;
}
