#pragma once
#import <UIKit/UIKit.h>

// Both input paths use the frame origin as the click position.
// Draw around that point without moving the frame or intercepting taps.
static inline void DragonInstallSelectionDot(UIImageView *pointer) {
    pointer.clipsToBounds = NO;
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(-5, -5, 10, 10)];
    dot.userInteractionEnabled = NO;
    dot.backgroundColor = [UIColor colorWithRed:1 green:.025 blue:.065 alpha:.60];
    dot.layer.cornerRadius = 5;
    dot.layer.borderWidth = 1;
    dot.layer.borderColor = [UIColor colorWithWhite:1 alpha:.85].CGColor;
    dot.layer.shadowColor = UIColor.blackColor.CGColor;
    dot.layer.shadowOffset = CGSizeZero;
    dot.layer.shadowOpacity = .7;
    dot.layer.shadowRadius = 1;
    dot.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:dot.bounds].CGPath;
    [pointer addSubview:dot];
}
