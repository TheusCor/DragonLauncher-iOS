#ifndef DRAGON_MENU_CHORD_H
#define DRAGON_MENU_CHORD_H
#include <stdbool.h>
enum { DragonCenterView=1,DragonCenterMenu=2 };
#define DRAGON_CENTER_WINDOW 0.18
typedef struct { unsigned held,pending,forwarded; bool blocked; double since; } DragonMenuChord;
typedef struct { unsigned press,release; bool toggle; } DragonCenterActions;
static inline void DragonMenuChordCancel(DragonMenuChord *s){
    s->pending=0;s->forwarded=0;s->blocked=s->held!=0;s->since=0;
}
static inline void DragonMenuChordObserveInactive(DragonMenuChord *s,unsigned bit,bool down){
    if(down)s->held|=bit;else s->held&=~bit;
    DragonMenuChordCancel(s);
}
static inline DragonCenterActions DragonMenuChordTick(DragonMenuChord *s,double now){
    DragonCenterActions a={0};
    if(!s->blocked&&s->pending&&now-s->since>=DRAGON_CENTER_WINDOW){
        a.press=s->pending;s->forwarded|=s->pending;s->pending=0;
    }
    return a;
}
static inline DragonCenterActions DragonMenuChordEvent(DragonMenuChord *s,unsigned bit,bool down,double now){
    DragonCenterActions a=DragonMenuChordTick(s,now);
    if(down){
        if(s->held&bit)return a;
        s->held|=bit;
        if(s->blocked)return a;
        if(s->pending){
            s->pending=0;s->blocked=true;a.toggle=true;return a;
        }
        if(s->forwarded){a.press|=bit;s->forwarded|=bit;}
        else{s->pending=bit;s->since=now;}
    }else{
        if(!(s->held&bit))return a;
        s->held&=~bit;
        if(s->blocked){if(!s->held)s->blocked=false;return a;}
        if(s->pending&bit){a.press|=bit;a.release|=bit;s->pending&=~bit;}
        if(s->forwarded&bit){a.release|=bit;s->forwarded&=~bit;}
    }
    return a;
}
#endif
