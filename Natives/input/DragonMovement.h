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
#endif
