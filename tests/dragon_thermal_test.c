#include <assert.h>
#include <stdio.h>
#include "../Natives/DragonThermal.h"

static void run(int cap, unsigned cost, unsigned expected) {
    DragonPacer p={0};
    uint64_t t=1;
    assert(DragonWaitNs(&p,cap,t)==0);
    for(int i=0;i<1000;i++){
        t+=cost;
        uint64_t wait=DragonWaitNs(&p,cap,t);
        assert(wait==expected);
        p.previous=t+=wait;
    }
}
int main(void){
    DragonHeatPolicy h={0};
    for(int i=0;i<4;i++)assert(!DragonHeatStep(&h,0,i));
    assert(!DragonHeatStep(&h,1,0));
    assert(!DragonHeatStep(&h,1,1));
    assert(DragonHeatStep(&h,1,2)==45);
    assert(DragonHeatStep(&h,1,3)==30);
    for(int i=0;i<9;i++)assert(DragonHeatStep(&h,1,2)==30);
    assert(DragonHeatStep(&h,1,2)==45);
    for(int i=0;i<9;i++)assert(DragonHeatStep(&h,1,1)==45);
    assert(DragonHeatStep(&h,1,2)==45 && !h.cooler);
    for(int i=0;i<10;i++)DragonHeatStep(&h,1,0);
    assert(!h.cap);
    assert(DragonHeatStep(&h,1,3)==30);
    assert(!DragonHeatStep(&h,0,3));
    run(45,10000000,12222222);
    run(30,16000000,17333333);
    run(45,26000000,0);
    run(30,50000000,0);
    run(45,22100000,0);
    run(0,1000000,0);
    DragonPacer p={100,30};
    assert(!DragonWaitNs(&p,45,101));
    assert(!DragonWaitNs(&p,45,100));
    assert(!DragonWaitNs(&p,0,102));
    puts("P9 thermal opt-in, recovery and pacing passed (6000 simulated frames)");
}
