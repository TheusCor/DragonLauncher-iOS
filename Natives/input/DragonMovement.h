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
#endif
