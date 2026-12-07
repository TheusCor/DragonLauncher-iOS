#pragma once
#import <UIKit/UIKit.h>

// Shared appearance helpers. Keep these scoped to launcher screens, never game surfaces.
static inline UIColor *DragonGlassRed(void) {
    return [UIColor colorWithRed:0.85 green:0.086 blue:0.125 alpha:1];
}
static inline UIColor *DragonGlassCard(void) {
    if (UIAccessibilityIsReduceTransparencyEnabled()) return [UIColor colorWithWhite:0.13 alpha:1];
    return [UIColor colorWithRed:0.20 green:0.13 blue:0.14 alpha:0.80];
}
static inline UIColor *DragonGlassSelected(void) {
    return [UIColor colorWithRed:0.42 green:0.10 blue:0.13 alpha:0.88];
}
static inline UIImageView *DragonBackdrop(NSString *asset) {
    UIImageView *view = [[UIImageView alloc] initWithImage:[UIImage imageNamed:asset]];
    view.backgroundColor = [UIColor colorWithRed:0.065 green:0.035 blue:0.04 alpha:1];
    view.contentMode = UIViewContentModeScaleAspectFill;
    view.clipsToBounds = YES;
    view.userInteractionEnabled = NO;
    view.accessibilityElementsHidden = YES;
    view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    if (UIAccessibilityIsReduceTransparencyEnabled()) view.image = nil;
    return view;
}
static inline void DragonStyleTable(UITableView *table, NSString *asset) {
    table.backgroundColor = [UIColor colorWithRed:0.065 green:0.035 blue:0.04 alpha:1];
    table.backgroundView = DragonBackdrop(asset);
    table.separatorColor = [UIColor colorWithWhite:1 alpha:0.12];
}
static inline UIVisualEffectView *DragonGlassBar(void) {
    UIVisualEffect *effect = nil;
    if (!UIAccessibilityIsReduceTransparencyEnabled()) {
        if (@available(iOS 26.0, tvOS 26.0, *)) {
            UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
            glass.tintColor = [UIColor colorWithRed:0.30 green:0.12 blue:0.15 alpha:0.13];
            effect = glass;
        } else {
            effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
        }
    }
    UIVisualEffectView *view = [[UIVisualEffectView alloc] initWithEffect:effect];
    if (!effect) view.backgroundColor = [UIColor colorWithWhite:0.13 alpha:1];
    if (@available(iOS 26.0, tvOS 26.0, *)) {
        view.cornerConfiguration = [UICornerConfiguration capsuleConfiguration];
    } else {
        view.layer.cornerRadius = 27;
        view.clipsToBounds = YES;
    }
    return view;
}
static inline UIVisualEffectView *DragonMaterialPanel(void) {
    UIVisualEffect *effect = UIAccessibilityIsReduceTransparencyEnabled() ? nil :
        [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark];
    UIVisualEffectView *view = [[UIVisualEffectView alloc] initWithEffect:effect];
    view.backgroundColor = effect ? UIColor.clearColor : DragonGlassCard();
    view.contentView.backgroundColor = [UIColor colorWithRed:0.32 green:0.08 blue:0.10 alpha:0.12];
    view.layer.cornerRadius = 21;
    view.layer.borderWidth = 0.7;
    view.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.17].CGColor;
    view.clipsToBounds = YES;
    return view;
}

static inline UIVisualEffectView *DragonGlassSelection(void) {
    UIVisualEffect *effect = nil;
    BOOL reduced = UIAccessibilityIsReduceTransparencyEnabled();
    if (!reduced) {
        if (@available(iOS 26.0, tvOS 26.0, *)) {
            UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
            glass.tintColor = [DragonGlassRed() colorWithAlphaComponent:0.56];
            effect = glass;
        } else {
            effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark];
        }
    }
    UIVisualEffectView *view = [[UIVisualEffectView alloc] initWithEffect:effect];
    view.userInteractionEnabled = NO;
    view.accessibilityElementsHidden = YES;
    if (@available(iOS 26.0, tvOS 26.0, *)) {
        view.cornerConfiguration = [UICornerConfiguration capsuleConfiguration];
    }
    // A restrained tint and edge keep the selection readable even without refraction.
    view.backgroundColor = effect ? UIColor.clearColor : DragonGlassRed();
    view.contentView.backgroundColor = effect ? [DragonGlassRed() colorWithAlphaComponent:0.23] : UIColor.clearColor;
    view.layer.cornerRadius = 24;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.borderWidth = 0.65;
    view.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;
    view.clipsToBounds = YES;
    return view;
}
