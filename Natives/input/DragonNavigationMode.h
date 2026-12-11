#pragma once
#import "../LauncherPreferences.h"
// Explicit UI choice only. Gameplay bindings are not modified.
static inline BOOL DragonNavigationIsSelection(void){return getPrefBool(@"control.dragon_java_menu_selection");}
static inline void DragonSetNavigationSelection(BOOL selection){
    setPrefBool(@"control.dragon_java_menu_selection",selection);
    setPrefBool(@"control.dragon_native_mouse",!selection);
}
