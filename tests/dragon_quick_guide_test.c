#include "../Natives/input/DragonQuickGuideLayout.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    assert(DragonGuideStepPage(0,-1,5)==4);assert(DragonGuideStepPage(4,1,5)==0);
    assert(DragonGuideStepPage(0,-1,2)==1);assert(DragonGuideStepPage(1,1,2)==0);
    double sizes[][2]={{780,290},{350,710},{660,245},{320,450},{1000,700}};
    for(unsigned i=0;i<sizeof(sizes)/sizeof(*sizes);i++){
        double w=sizes[i][0],h=sizes[i][1];DragonGuideLayout l=DragonGuideMakeLayout(w,h);
        assert(l.columnWidth>0&&l.diagramWidth>0&&l.rowHeight>0);
        assert(l.rightX+l.columnWidth<=w+.01);
        assert(l.profile+l.tabs+3*l.gap+l.bodyHeight+l.detail+l.footer<=h+.01);
        if(l.wide){assert(l.diagramX>=l.columnWidth);assert(l.diagramX+l.diagramWidth<=l.rightX+.01);assert(9*l.rowHeight<=l.bodyHeight+.01);}
        else assert(l.diagramHeight+l.gap+9*l.rowHeight<=l.bodyHeight+.01);
    }
    puts("Visual Quick Guide page wrap and non-overlapping portrait/landscape layouts passed");return 0;
}
