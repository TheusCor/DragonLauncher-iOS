#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static inline int DragonPointerSize(long value) {
    return value == 12 || value == 20 ? (int)value : 16;
}

static inline int DragonPointerDiameter(void) {
    return DragonPointerSize([NSUserDefaults.standardUserDefaults integerForKey:@"org.theuscor.dragonlauncher.pointerDiameter"]);
}

// All calls run on the UI thread. A shared weak table reaches both the native
// gamepad and game overlay even when this header is imported in separate units.
static inline NSHashTable<UIView *> *DragonPointerRings(void) {
    NSUserDefaults *owner = NSUserDefaults.standardUserDefaults;
    const void *key = (const void *)sel_registerName("dragonLauncherPointerRings");
    NSHashTable<UIView *> *rings = objc_getAssociatedObject(owner, key);
    if (!rings) {
        rings = NSHashTable.weakObjectsHashTable;
        objc_setAssociatedObject(owner, key, rings, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return rings;
}

static inline void DragonSizeRing(UIView *ring, int diameter) {
    CGFloat radius = diameter * .5;
    ring.bounds = CGRectMake(-radius, -radius, diameter, diameter);
    ring.center = CGPointZero;
    ring.layer.cornerRadius = radius;
    ring.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:ring.bounds].CGPath;
}

static inline void DragonSetPointerDiameter(int diameter) {
    int size = DragonPointerSize(diameter);
    [NSUserDefaults.standardUserDefaults setInteger:size forKey:@"org.theuscor.dragonlauncher.pointerDiameter"];
    for (UIView *ring in DragonPointerRings()) DragonSizeRing(ring, size);
}

enum { DragonRingTag = 0x44524E47 };

// Keep the hotspot at the original frame origin. Both views are decorative.
static inline void DragonInstallSelectionDot(UIImageView *pointer) {
    if ([pointer viewWithTag:DragonRingTag]) return;
    pointer.clipsToBounds = NO;
    UIView *ring = [UIView new];
    ring.tag = DragonRingTag;
    ring.userInteractionEnabled = NO;
    ring.backgroundColor = [UIColor colorWithRed:1 green:.04 blue:.13 alpha:.25];
    ring.layer.borderWidth = 1;
    ring.layer.borderColor = [UIColor colorWithWhite:1 alpha:.9].CGColor;
    ring.layer.shadowColor = [UIColor colorWithRed:.92 green:.02 blue:.07 alpha:1].CGColor;
    ring.layer.shadowOpacity = .72;
    ring.layer.shadowRadius = 2.5;
    ring.layer.shadowOffset = CGSizeZero;
    DragonSizeRing(ring, DragonPointerDiameter());
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(-5, -5, 10, 10)];
    dot.userInteractionEnabled = NO;
    dot.backgroundColor = [UIColor colorWithRed:.96 green:.015 blue:.08 alpha:.7];
    dot.layer.cornerRadius = 5;
    [ring addSubview:dot];
    [pointer addSubview:ring];
    [DragonPointerRings() addObject:ring];
}

static inline void DragonPointerPulse(UIImageView *pointer) {
    if (!pointer || pointer.hidden || !pointer.window || UIAccessibilityIsReduceMotionEnabled()) return;
    UIView *ring = [pointer viewWithTag:DragonRingTag];
    if (!ring) return;
    CAKeyframeAnimation *pulse = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    pulse.values = @[@1, @0.82, @1.08, @1];
    pulse.duration = .16;
    [ring.layer addAnimation:pulse forKey:@"dragon.pointer.press"];
}
