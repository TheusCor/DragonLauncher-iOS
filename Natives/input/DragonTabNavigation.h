#pragma once
// Pure navigation policy shared by UIKit and host regression tests.
enum { DragonTabHome=0, DragonTabProfiles=1, DragonTabControls=2, DragonTabSettings=3, DragonTabCount=4 };
static inline int DragonTabStep(int current,int direction){
    if(current<0||current>=DragonTabCount||(direction!=1&&direction!=-1))return -1;
    return (current+direction+DragonTabCount)%DragonTabCount;
}
static inline int DragonTabSidebarPage(int tab){
    static const int pages[]={0,1,4,2};
    return tab>=0&&tab<DragonTabCount?pages[tab]:-1;
}
// Both shoulders together are deliberately ignored, not an implicit RB.
static inline int DragonTabShoulderDirection(int leftEdge,int rightEdge,int leftHeld,int rightHeld){
    if(leftHeld&&rightHeld)return 0;
    return leftEdge&&!rightHeld?-1:rightEdge&&!leftHeld?1:0;
}
