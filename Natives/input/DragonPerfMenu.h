#pragma once
#include <stdbool.h>

// A pending press belongs solely to the native Performance row. Once the
// long action fires, a late A release must never toggle the monitor.
typedef struct { bool pending; double deadline; } DragonPerfHold;
typedef enum { DragonPerfIgnore, DragonPerfToggle, DragonPerfOpen } DragonPerfGesture;
static inline void DragonPerfBegin(DragonPerfHold *hold, double now) {
    *hold=(DragonPerfHold){true,now+0.45};
}
static inline DragonPerfGesture DragonPerfAdvance(DragonPerfHold *hold,
                                                   bool focused, bool release, double now) {
    if(!hold->pending)return DragonPerfIgnore;
    if(focused && !release && now<hold->deadline)return DragonPerfIgnore;
    hold->pending=false;
    if(!focused)return DragonPerfIgnore;
    return now>=hold->deadline ? DragonPerfOpen : DragonPerfToggle;
}
