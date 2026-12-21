#include "../Natives/DragonOptimizer.h"
#include <assert.h>
int main(void){
    assert(DragonProfile(-1)==DragonAdaptive && DragonProfile(3)==DragonAdaptive);
    for(int remaining=240;remaining>0;remaining--){
        int group=DragonBlock(remaining);
        assert(group==1+(240-remaining)/60);
        assert(DragonBlockProfile(group)==((remaining>60 && remaining<=180)?DragonEco:DragonStandard));
    }
    for(int heat=0;heat<4;heat++){
        for(int power=0;power<2;power++){
            assert(DragonHUDRate(DragonStandard,heat,power)==0);
            assert(DragonHUDRate(DragonEco,heat,power)==15);
            int rate=DragonHUDRate(DragonAdaptive,heat,power);
            assert(rate==((heat>=2 || power)?15:30));
            assert(DragonHUDSeconds(rate,1)==1);
            assert(DragonHUDSeconds(rate,0)==(rate==15?2:1));
        }
    }
}
