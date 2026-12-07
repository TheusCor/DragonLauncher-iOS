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
    DragonSprintState s={0};
    assert(!DragonSprintUpdate(&s,DragonW,1,1));
    assert(!DragonSprintUpdate(&s,0,1.1,1));
    assert(DragonSprintRetap(&s,0,-30,r,d,1.2));
    assert(!DragonSprintRetap(&s,0,30,r,d,1.2));
    assert(!DragonSprintRetap(&s,100,-30,r,d,1.2));
    assert(!DragonSprintRetap(&s,0,-5,r,d,1.2));
    assert(DragonSprintUpdate(&s,DragonW,1.2,1));
    assert(DragonSprintUpdate(&s,DragonW|DragonD,1.25,1));
    assert(!DragonSprintUpdate(&s,DragonD,1.3,1));
    assert(!DragonSprintArmed(&s,1.31));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,2,1));
    assert(!DragonSprintUpdate(&s,0,2.1,1));
    assert(!DragonSprintUpdate(&s,DragonW,2.5,1));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,3,1));
    assert(!DragonSprintUpdate(&s,0,3.7,1));
    assert(!DragonSprintArmed(&s,3.71));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,4,1));
    assert(!DragonSprintUpdate(&s,0,4.1,1));
    assert(!DragonSprintUpdate(&s,DragonA,4.15,1));
    assert(!DragonSprintUpdate(&s,DragonW,4.2,1));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,5,1));
    assert(!DragonSprintUpdate(&s,0,5.1,1));
    assert(!DragonSprintUpdate(&s,DragonW,5.2,0));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,6,1));
    assert(!DragonSprintUpdate(&s,0,6.1,1));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,6.2,1));
    DragonSprintReset(&s);
    assert(!DragonSprintUpdate(&s,DragonW,7,1));
    assert(!DragonSprintUpdate(&s,0,7.1,1));
    assert(DragonSprintUpdate(&s,DragonW,7.2,1));
    assert(!DragonSprintUpdate(&s,0,7.3,1));
    assert(!DragonSprintArmed(&s,7.31));
    puts("Dragon movement: eight directions, deadzone, neutral, invalid input and sprint gestures passed");
    return 0;
}
