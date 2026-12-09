#include "../Natives/input/DragonTouchCursor.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    assert(DragonTouchCursorGain(0,0) == 0);
    assert(DragonTouchCursorGain(.5,0) == .25);
    assert(DragonTouchCursorGain(0,-.5) == .25);
    assert(DragonTouchCursorGain(.5,.5) == .5);
    assert(DragonTouchCursorGain(1,1) == 1);
    assert(DragonTouchCursorGain(NAN,0) == 0);
    assert(DragonTouchCursorFrameScale(1,0) == 0);
    assert(DragonTouchCursorFrameScale(1,2) == 0);
    assert(fabs(DragonTouchCursorFrameScale(1.0+1.0/60,1)-1)<1e-9);
    assert(DragonTouchCursorFrameScale(10,1) == 3);
    puts("Dragon touch menu cursor gain and timing passed");
    return 0;
}
