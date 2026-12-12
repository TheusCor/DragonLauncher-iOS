#pragma once
#include <math.h>
typedef struct {
    int wide;
    double profile,tabs,gap,detail,footer,bodyHeight,diagramX,diagramWidth,diagramHeight,columnWidth,rightX,rowHeight;
} DragonGuideLayout;
static inline int DragonGuideStepPage(int current,int direction,int count){
    if(count<1)return 0;
    if(current<0||current>=count)current=0;
    return (current+(direction<0?-1:1)+count)%count;
}
static inline DragonGuideLayout DragonGuideMakeLayout(double width,double height){
    DragonGuideLayout l={0};width=fmax(1,width);height=fmax(1,height);
    l.wide=width>=height*1.35;
    l.gap=4;l.profile=17;l.tabs=29;l.detail=l.wide?39:48;l.footer=29;
    double fixed=l.profile+l.tabs+l.detail+l.footer+3*l.gap;
    if(height-fixed<108){double factor=fmax(.25,height/(fixed+108));l.profile*=factor;l.tabs*=factor;l.detail*=factor;l.footer*=factor;l.gap*=factor;fixed=l.profile+l.tabs+l.detail+l.footer+3*l.gap;}
    l.bodyHeight=fmax(1,height-fixed);
    if(l.wide){
        l.columnWidth=width*.29;l.rightX=width-l.columnWidth;
        l.diagramX=l.columnWidth+l.gap;l.diagramWidth=fmax(1,width-2*l.columnWidth-2*l.gap);
        l.diagramHeight=l.bodyHeight;l.rowHeight=l.bodyHeight/9;
    }else{
        l.columnWidth=(width-l.gap)/2;l.rightX=l.columnWidth+l.gap;
        l.diagramWidth=width;l.diagramHeight=fmin(width*.64,l.bodyHeight*.42);
        l.rowHeight=fmax(1,l.bodyHeight-l.diagramHeight-l.gap)/9;
    }
    return l;
}
