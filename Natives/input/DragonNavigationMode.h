#pragma once
#import "../LauncherPreferences.h"
// Explicit UI choice only. Gameplay bindings are not modified.
static inline BOOL DragonNavigationIsSelection(void){return getPrefBool(@"control.dragon_java_menu_selection");}
static inline void DragonSetNavigationSelection(BOOL selection){
    setPrefBool(@"control.dragon_java_menu_selection",selection);
    setPrefBool(@"control.dragon_native_mouse",!selection);
}

static inline UISegmentedControl *DragonNavigationSegment(id target,SEL action){
    UISegmentedControl *segment=[[UISegmentedControl alloc] initWithItems:@[@"Mouse",NSLocalizedString(@"dragon.gamepad.select_short",nil)]];
    segment.frame=CGRectMake(0,0,136,32);
    segment.selectedSegmentIndex=DragonNavigationIsSelection()?1:0;
    segment.selectedSegmentTintColor=[UIColor colorWithRed:.53 green:.11 blue:.19 alpha:1];
    [segment setTitleTextAttributes:@{NSForegroundColorAttributeName:UIColor.whiteColor,NSFontAttributeName:[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold]} forState:UIControlStateNormal];
    [segment addTarget:target action:action forControlEvents:UIControlEventValueChanged];
    return segment;
}
