#pragma once
#include "DragonThermal.h"
// Monitoring profiles are independent of the optional frame budget.
enum { DragonAdaptive, DragonEco, DragonStandard };
static inline int DragonProfile(int value) {
    return value==DragonEco || value==DragonStandard ? value : DragonAdaptive;
}
static inline int DragonHUDRate(int profile,int thermal,int lowPower) {
    if(profile==DragonStandard)return 0; // original, once per display tick
    if(profile==DragonEco || thermal>=2 || lowPower)return 15;
    return 30;
}
static inline int DragonHUDSeconds(int rate,int recording) {
    return !recording && rate==15 ? 2 : 1;
}
// Four active minutes, P4 / Economy / Economy / P4.
static inline int DragonBlock(double remaining) {
    return remaining>180?1:remaining>120?2:remaining>60?3:4;
}
static inline int DragonBlockProfile(int block) {
    return block==2 || block==3 ? DragonEco : DragonStandard;
}
#ifdef __OBJC__
#import "DragonProbe.h"
static inline BOOL DragonThermalGuardEnabled(void) {
    return [NSUserDefaults.standardUserDefaults boolForKey:@"org.theuscor.dragonlauncher.thermalGuard"];
}
static inline void DragonSetThermalGuard(BOOL enabled) {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:@"org.theuscor.dragonlauncher.thermalGuard"];
}
static inline int DragonSelectedProfile(void) {
    return DragonProfile((int)[NSUserDefaults.standardUserDefaults integerForKey:@"org.theuscor.dragonlauncher.hudPolicy"]);
}
static inline NSString *DragonPolicyName(void) {
    return @[@"adaptive",@"eco",@"standard"][DragonSelectedProfile()];
}
#endif
