#include <assert.h>
#include <stdio.h>
#include "../Natives/input/DragonMovement.h"
int main(void) {
    const double r=40, d=.25;
    assert(DragonMovementMask(0,0,r,d)==0);
    assert(DragonMovementMask(9,0,r,d)==0);
    assert(DragonMovementMask(10,0,r,d)==0);
    assert(DragonMovementMask(11,0,r,d)==DragonD);
    assert(DragonMovementMask(0,-40,r,d)==DragonW);
    assert(DragonMovementMask(-40,0,r,d)==DragonA);
    assert(DragonMovementMask(0,40,r,d)==DragonS);
    assert(DragonMovementMask(30,-30,r,d)==(DragonW|DragonD));
    assert(DragonMovementMask(-30,-30,r,d)==(DragonW|DragonA));
    assert(DragonMovementMask(-30,30,r,d)==(DragonS|DragonA));
    assert(DragonMovementMask(30,30,r,d)==(DragonS|DragonD));
    assert(DragonMovementMask(40,-5,r,d)==DragonD);
    assert(DragonMovementMask(0,0,0,d)==0);
    assert(DragonMovementMask(NAN,40,r,d)==0);
    assert(DragonMovementMask(40,0,r,NAN)==0);
    for(int x=-80;x<=80;x++) for(int y=-80;y<=80;y++) {
        uint8_t m=DragonMovementMask(x,y,r,d);
        assert((m&(DragonW|DragonS))!=(DragonW|DragonS));
        assert((m&(DragonA|DragonD))!=(DragonA|DragonD));
        assert(m<16);
    }
    puts("Dragon movement: eight directions, deadzone, neutral and invalid input passed");
    return 0;
}
