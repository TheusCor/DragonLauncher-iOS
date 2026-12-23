#pragma once

// remaining is active gameplay time only. At exactly 300 seconds remaining,
// the next instruction and its first measurement window belong to phase 2.
static inline int DragonGuidePhase(double remaining) {
    if (remaining >= 360) return 1;
    if (!(remaining > 0)) return 6;
    for (int phase = 1; phase <= 6; ++phase)
        if (remaining > 360 - 60 * phase) return phase;
    return 6;
}

static inline int DragonGuideSeconds(double remaining) {
    if (remaining >= 360) return 60;
    if (!(remaining > 0)) return 0;
    double seconds = remaining - (360 - 60 * DragonGuidePhase(remaining));
    int whole = (int)seconds;
    return whole + (seconds > whole);
}
