#ifndef DRAGON_MOVEMENT_H
#define DRAGON_MOVEMENT_H
#include <math.h>
#include <stdint.h>
enum { DragonW = 1, DragonA = 2, DragonS = 4, DragonD = 8 };
// x positive right, y positive down. Deadzone and travel are in the same units.
// Minecraft Java receives discrete WASD, not proportional analog velocity.
static inline uint8_t DragonMovementMask(double x, double y, double travel, double deadzone) {
    if (!isfinite(x) || !isfinite(y) || !isfinite(travel) ||
        !isfinite(deadzone) || travel <= 0 || hypot(x,y) <= travel * deadzone) return 0;
    int sector = (int)floor((atan2(-y,x) * 180.0 / 3.14159265358979323846 + 360.0 + 22.5) / 45.0) % 8;
    const uint8_t masks[] = {DragonD, DragonW|DragonD, DragonW, DragonW|DragonA,
        DragonA, DragonS|DragonA, DragonS, DragonS|DragonD};
    return masks[sector];
}
// Monotonic gesture timestamps in seconds. Only a short forward action arms sprint.
typedef struct { uint8_t mask, armed, sprint; double began, released; } DragonSprintState;
static inline void DragonSprintReset(DragonSprintState *s) { *s=(DragonSprintState){0}; }
static inline int DragonSprintArmed(const DragonSprintState *s,double now) {
    return s->armed && isfinite(now) && now>=s->released && now-s->released<=.32;
}
static inline int DragonSprintUpdate(DragonSprintState *s,uint8_t mask,double now,int enabled) {
    if (!enabled || !isfinite(now)) { DragonSprintReset(s); s->mask=mask; return 0; }
    int was=s->mask&DragonW, forward=mask&DragonW;
    if (!DragonSprintArmed(s,now)) s->armed=0;
    if (forward && !was) {
        s->sprint=s->armed; s->armed=0; s->began=now;
    } else if (!forward && was) {
        s->armed=!s->sprint && mask==0 && now>=s->began && now-s->began<=.45;
        s->released=now; s->sprint=0;
    } else if (!forward && mask) {
        s->armed=s->sprint=0;
    }
    s->mask=mask;
    return s->sprint;
}
static inline int DragonSprintRetap(const DragonSprintState *s,double x,double y,double travel,double deadzone,double now) {
    return DragonSprintArmed(s,now) && isfinite(x) && isfinite(y) && isfinite(travel) && travel>0 &&
        y<0 && fabs(x)<=-y*.85 && hypot(x,y)<=travel*2.2 &&
        (DragonMovementMask(x,y,travel,deadzone)&DragonW);
}
// Two stationary taps in the free movement area are an explicit forward
// sprint gesture, even when the floating stick has no persistent center.
// A short completed tap requests a forward pulse; the second must be nearby or ahead.
typedef struct { uint8_t armed; double x,y,released; } DragonTapState;
static inline void DragonTapReset(DragonTapState *s) { *s=(DragonTapState){0}; }
static inline void DragonTapFinish(DragonTapState *s,double x,double y,double duration,double excursion,double now,int enabled) {
    DragonTapReset(s);
    if (!enabled || !isfinite(x) || !isfinite(y) || !isfinite(now) ||
        !isfinite(duration) || duration<0 || duration>.22 ||
        !isfinite(excursion) || excursion<0 || excursion>8.0) return;
    s->armed=1; s->x=x; s->y=y; s->released=now;
}
static inline int DragonTapConsume(DragonTapState *s,double x,double y,double travel,double now,int enabled) {
    double dx=x-s->x, dy=y-s->y;
    double radius=fmax(12.0,fmin(26.0,travel*.70));
    int valid=enabled && s->armed && isfinite(now) && now>=s->released &&
        now-s->released<=.32 && isfinite(x) && isfinite(y) &&
        isfinite(travel) && travel>0 &&
        (hypot(dx,dy)<=radius || (dy<0 && fabs(dx)<=-dy*.85 && hypot(dx,dy)<=travel*1.8));
    DragonTapReset(s);
    return valid;
}
// Explicit second stationary tap: engage forward sprint immediately.
// Releasing or leaving forward direction follows normal sprint state rules.
static inline void DragonSprintStartTap(DragonSprintState *s,double now) {
    *s=(DragonSprintState){.mask=DragonW,.sprint=1,.began=now};
}
// A stationary first tap must produce a real W down/up, not just prime Ctrl.
// At normal Minecraft tick rate, 90ms per phase allows a game tick to
// observe both states. The main-queue runtime schedules the next phase
// from the actual release, rather than collapsing overdue deadlines.
#define DRAGON_TAP_PULSE_SECONDS .09
#define DRAGON_TAP_GAP_SECONDS .09
enum { DragonTapIdle=0, DragonTapPulse=1, DragonTapGap=2 };
typedef struct {
    uint8_t phase, pendingMask, pendingSprint;
} DragonTapSequence;
static inline void DragonTapSequenceReset(DragonTapSequence *s) { *s=(DragonTapSequence){0}; }
static inline void DragonTapSequenceBegin(DragonTapSequence *s) {
    DragonTapSequenceReset(s); s->phase=DragonTapPulse;
}
static inline int DragonTapSequenceDefer(DragonTapSequence *s,uint8_t mask,int sprint) {
    if (s->phase==DragonTapIdle) return 0;
    s->pendingMask=mask; s->pendingSprint=sprint!=0; return 1;
}
static inline void DragonTapSequenceRelease(DragonTapSequence *s) {
    if (s->phase==DragonTapPulse) s->phase=DragonTapGap;
}
static inline uint8_t DragonTapSequenceResume(DragonTapSequence *s,int *sprint) {
    if (s->phase!=DragonTapGap) { *sprint=0; return 0; }
    uint8_t mask=s->pendingMask; *sprint=s->pendingSprint;
    DragonTapSequenceReset(s); return mask;
}
#endif
