#include "../Natives/input/DragonMenuChord.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    DragonMenuChord s={0};DragonCenterActions a;
    a=DragonMenuChordEvent(&s,DragonCenterView,true,1);assert(!a.press&&!a.toggle);
    a=DragonMenuChordEvent(&s,DragonCenterMenu,true,1.1);assert(a.toggle&&!a.press&&!a.release);
    DragonMenuChordCancel(&s);
    a=DragonMenuChordEvent(&s,DragonCenterView,false,1.2);assert(!a.release&&!a.toggle&&s.blocked);
    a=DragonMenuChordEvent(&s,DragonCenterMenu,false,1.3);assert(!a.release&&!s.blocked);
    a=DragonMenuChordEvent(&s,DragonCenterMenu,true,2);assert(!a.press);
    a=DragonMenuChordEvent(&s,DragonCenterView,true,2.1);assert(a.toggle);
    DragonMenuChordEvent(&s,DragonCenterMenu,false,2.2);DragonMenuChordEvent(&s,DragonCenterView,false,2.3);
    a=DragonMenuChordEvent(&s,DragonCenterView,true,3);assert(!a.press);
    a=DragonMenuChordEvent(&s,DragonCenterView,false,3.05);assert(a.press==DragonCenterView&&a.release==DragonCenterView);
    a=DragonMenuChordEvent(&s,DragonCenterMenu,true,4);assert(!a.press);
    a=DragonMenuChordTick(&s,4.2);assert(a.press==DragonCenterMenu);
    a=DragonMenuChordEvent(&s,DragonCenterView,true,4.3);assert(a.press==DragonCenterView&&!a.toggle);
    a=DragonMenuChordEvent(&s,DragonCenterMenu,false,4.4);assert(a.release==DragonCenterMenu);
    a=DragonMenuChordEvent(&s,DragonCenterView,false,4.5);assert(a.release==DragonCenterView);
    DragonMenuChordEvent(&s,DragonCenterMenu,true,5);DragonMenuChordCancel(&s);
    a=DragonMenuChordTick(&s,6);assert(!a.press);
    a=DragonMenuChordEvent(&s,DragonCenterView,true,6.1);assert(!a.press&&!a.toggle);
    DragonMenuChordEvent(&s,DragonCenterView,false,6.2);DragonMenuChordEvent(&s,DragonCenterMenu,false,6.3);
    DragonMenuChordObserveInactive(&s,DragonCenterView,true);
    a=DragonMenuChordEvent(&s,DragonCenterMenu,true,7);assert(!a.toggle&&!a.press);
    DragonMenuChordObserveInactive(&s,DragonCenterView,false);DragonMenuChordObserveInactive(&s,DragonCenterMenu,false);
    a=DragonMenuChordEvent(&s,DragonCenterView,true,8);assert(!a.press);
    a=DragonMenuChordEvent(&s,DragonCenterView,false,8.5);assert(a.press==DragonCenterView&&a.release==DragonCenterView);
    puts("Dragon Menu chord: simultaneous, reverse, single, hold, release and cancellation passed");
    return 0;
}
