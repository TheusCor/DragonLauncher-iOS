#pragma once
#include <math.h>
#include <stdbool.h>

// The input is the planned presentation time, never the callback arrival time.
// Advance once after a missed deadline. Do not replay a backlog or a long pause.
static inline double DLWFrameDelta(double *previous, double target, int fps) {
    if (!isfinite(target) || target <= *previous || fps <= 0) return 0;
    double prior = *previous;
    *previous = target;
    if (prior == 0) return 0;
    return fmin(target - prior, fmin(.12, 2.0 / fps));
}

// Delayed and finished terrain stays fixed until a reveal changes its scale.
static inline bool DLWUpdateRise(float *cached, float next) {
    if (*cached == next) return false;
    *cached = next;
    return true;
}
