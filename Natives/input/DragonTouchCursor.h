#ifndef DRAGON_TOUCH_CURSOR_H
#define DRAGON_TOUCH_CURSOR_H
#include <math.h>
static inline double DragonTouchCursorGain(double x, double y) {
    if (!isfinite(x) || !isfinite(y)) return 0;
    return fmin(1.0, x*x + y*y);
}
static inline double DragonTouchCursorFrameScale(double now, double previous) {
    if (!isfinite(now) || !isfinite(previous) || previous <= 0 || now <= previous) return 0;
    return fmin(3.0, (now - previous) * 60.0);
}
#endif
