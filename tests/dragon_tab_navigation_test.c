#include "../Natives/input/DragonTabNavigation.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    for(int i=0;i<DragonTabCount;i++){
        assert(DragonTabStep(i,1)==(i+1)%4);
        assert(DragonTabStep(i,-1)==(i+3)%4);
        int cur=i;for(int j=0;j<4;j++)cur=DragonTabStep(cur,1);assert(cur==i);
        cur=i;for(int j=0;j<4;j++)cur=DragonTabStep(cur,-1);assert(cur==i);
    }
    assert(DragonTabSidebarPage(0)==0&&DragonTabSidebarPage(1)==1&&DragonTabSidebarPage(2)==4&&DragonTabSidebarPage(3)==2);
    assert(DragonTabStep(-1,1)==-1&&DragonTabStep(4,-1)==-1&&DragonTabStep(0,0)==-1);
    assert(DragonTabSidebarPage(-1)==-1&&DragonTabSidebarPage(4)==-1);
    assert(DragonTabShoulderDirection(1,0,1,0)==-1);
    assert(DragonTabShoulderDirection(0,1,0,1)==1);
    assert(DragonTabShoulderDirection(1,1,1,1)==0);
    assert(DragonTabShoulderDirection(0,1,1,1)==0);
    assert(DragonTabShoulderDirection(0,0,1,0)==0);
    puts("Four tabs, reverse wrap, sidebar mapping and shoulder edges passed");
    return 0;
}
