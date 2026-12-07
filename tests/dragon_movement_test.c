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
    DragonTapState taps={0};
    DragonTapFinish(&taps,100,100,.09,2,10,1);
    assert(DragonTapConsume(&taps,100,100,r,10.15,1)); // same-position double tap
    assert(!DragonTapConsume(&taps,100,100,r,10.16,1)); // consumed, no triple tap
    DragonTapFinish(&taps,100,100,.1,0,11,1);
    assert(DragonTapConsume(&taps,102,75,r,11.15,1)); // ahead
    DragonTapFinish(&taps,100,100,.1,0,12,1);
    assert(!DragonTapConsume(&taps,150,150,r,12.15,1)); // unrelated reposition
    DragonTapFinish(&taps,100,100,.1,0,13,1);
    assert(!DragonTapConsume(&taps,100,100,r,13.5,1)); // expired
    DragonTapFinish(&taps,100,100,.4,0,14,1);
    assert(!DragonTapConsume(&taps,100,100,r,14.1,1)); // long hold
    DragonTapFinish(&taps,100,100,.1,20,15,1);
    assert(!DragonTapConsume(&taps,100,100,r,15.1,1)); // drag, not tap
    DragonTapFinish(&taps,100,100,.1,0,16,1);
    assert(!DragonTapConsume(&taps,100,100,r,16.1,0)); // disabled
    DragonTapFinish(&taps,100,100,.1,0,17,1);
    DragonTapReset(&taps);
    assert(!DragonTapConsume(&taps,100,100,r,17.1,1)); // interruption
    DragonSprintStartTap(&s,18);
    assert(DragonSprintUpdate(&s,DragonW,18.01,1));
    assert(DragonSprintUpdate(&s,DragonW|DragonA,18.1,1));
    assert(!DragonSprintUpdate(&s,0,18.2,1));
    assert(!DragonSprintArmed(&s,18.21));
    DragonSprintStartTap(&s,19);
    assert(!DragonSprintUpdate(&s,DragonS,19.1,1));
    DragonTapSequence seq={0};
    int sprint=0;
    assert(!DragonTapSequenceDefer(&seq,DragonW,1));
    DragonTapSequenceBegin(&seq);
    assert(seq.phase==DragonTapPulse);
    assert(DragonTapSequenceDefer(&seq,DragonW,1)); // rapid second touch
    DragonTapSequenceRelease(&seq);
    assert(seq.phase==DragonTapGap);
    assert(DragonTapSequenceDefer(&seq,DragonW|DragonD,1)); // steering during gap
    assert(DragonTapSequenceResume(&seq,&sprint)==(DragonW|DragonD) && sprint);
    assert(seq.phase==DragonTapIdle);
    DragonTapSequenceBegin(&seq);
    DragonTapSequenceRelease(&seq);
    assert(DragonTapSequenceResume(&seq,&sprint)==0 && !sprint); // isolated tap
    DragonTapSequenceBegin(&seq);
    assert(DragonTapSequenceDefer(&seq,DragonW,1));
    DragonTapSequenceReset(&seq); // interrupted or unrelated touch
    assert(DragonTapSequenceResume(&seq,&sprint)==0 && !sprint);
    DragonTapSequenceBegin(&seq);
    DragonTapSequenceRelease(&seq);
    assert(DragonTapSequenceDefer(&seq,DragonW,1));
    assert(DragonTapSequenceDefer(&seq,0,0)); // return to neutral before resume
    assert(DragonTapSequenceResume(&seq,&sprint)==0 && !sprint);
    puts("Dragon movement: directional math, sprint swipes, stationary taps and separated W pulse phases passed");
    return 0;
}
