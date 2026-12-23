#pragma once
#include <stdint.h>

// Per-session policy, polled once per second. Apply more restrictive states
// immediately. Require ten consecutive cooler samples before relaxing.
typedef struct { int cap, cooler; } DragonHeatPolicy;
static inline int DragonHeatStep(DragonHeatPolicy *p, int enabled, int state) {
    if (!enabled || state<0 || state>3) {
        p->cooler=p->cap=0;
        return 0;
    }
    int target=state==3 ? 30 : state==2 ? 45 : 0;
    if (target==p->cap || !p->cap || (target && target<p->cap) || ++p->cooler>=10) {
        p->cooler=0;
        p->cap=target;
    }
    return p->cap;
}
typedef struct { uint64_t previous; int cap; } DragonPacer;
// Cadence includes time already spent drawing or waiting. Never accumulate
// debt, retry on interruption or sleep for a slow frame.
static inline uint64_t DragonWaitNs(DragonPacer *p,int cap,uint64_t now) {
    uint64_t prev=p->previous;
    p->previous=now;
    if (!prev || prev>=now || p->cap!=cap || (cap!=30 && cap!=45)) {
        p->cap=cap;
        return 0;
    }
    uint64_t period=1000000000ULL/(unsigned)cap;
    uint64_t elapsed=now-prev;
    return elapsed+250000ULL<period ? period-elapsed : 0;
}
