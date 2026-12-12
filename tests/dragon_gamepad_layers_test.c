#include "../Natives/input/DragonGamepadLayers.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    DragonLayerState s={0};
    DragonLayerPress(&s,DragonLayerLB,1);assert(DragonLayerRelease(&s,DragonLayerLB,1.1));
    DragonLayerPress(&s,DragonLayerRB,2);assert(!DragonLayerRelease(&s,DragonLayerRB,2.5));
    DragonLayerPress(&s,DragonLayerLB,3);assert(DragonLayerTarget(&s)==1);assert(!DragonLayerRelease(&s,1,3.1));
    DragonLayerPress(&s,2,4);DragonLayerPress(&s,1,4.1);assert(DragonLayerTarget(&s)==3);
    assert(!DragonLayerRelease(&s,2,4.2));assert(DragonLayerTarget(&s)==1);assert(!DragonLayerRelease(&s,1,4.3));
    DragonLayerPress(&s,1,5);DragonLayerReset(&s);assert(!DragonLayerRelease(&s,1,5.1));assert(!DragonLayerTarget(&s));
    assert(DragonLayerResolve(69,false,GLFW_KEY_UNKNOWN)==69);
    assert(DragonLayerResolve(69,true,70)==70);
    assert(DragonLayerResolve(69,true,-4)==-4);
    assert(DragonLayerSupports(GLFW_GAMEPAD_BUTTON_A)&&DragonLayerSupports(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER));
    assert(!DragonLayerSupports(GLFW_GAMEPAD_BUTTON_GUIDE)&&!DragonLayerSupports(GLFW_GAMEPAD_BUTTON_BACK)&&!DragonLayerSupports(GLFW_GAMEPAD_BUTTON_START));
    assert(DragonLayerModifierValid(GLFW_KEY_LEFT_CONTROL)&&DragonLayerModifierValid(GLFW_KEY_LEFT_SHIFT)&&DragonLayerModifierValid(GLFW_KEY_LEFT_ALT));
    assert(!DragonLayerModifierValid(GLFW_KEY_C)&&!DragonLayerModifierValid(-4));
    assert(DragonLayerMayRetain(1,2,true,true,GLFW_KEY_X));
    assert(!DragonLayerMayRetain(1,2,false,true,GLFW_KEY_X));
    assert(!DragonLayerMayRetain(1,2,true,false,GLFW_KEY_X));
    assert(!DragonLayerMayRetain(1,2,true,true,GLFW_KEY_LEFT_CONTROL));
    assert(!DragonLayerMayRetain(1,2,true,true,-3));
    assert(!DragonLayerMayRetain(1,3,true,true,GLFW_KEY_X));
    assert(!DragonLayerMayRetain(1,0,true,true,GLFW_KEY_X));
    assert(!DragonLayerMayRetain(2,1,true,true,GLFW_KEY_X));
    assert(DragonLayerRetainedCount(2,1)==1&&DragonLayerRetainedCount(1,2)==1&&DragonLayerRetainedCount(2,0)==0);
    assert(DragonLayerResolve(GLFW_KEY_F,true,GLFW_KEY_UNKNOWN)==GLFW_KEY_UNKNOWN);
    assert(DragonLayerResolve(GLFW_KEY_F,false,GLFW_KEY_UNKNOWN)==GLFW_KEY_F);
    assert(DragonGamepadKeyboard!=GLFW_KEY_UNKNOWN);
    assert(DragonLayerPrefixValid(GLFW_KEY_R)&&!DragonLayerPrefixValid(-3));
    puts("Layer tap/hold, dual shoulders, inheritance, modifier validation and context reset passed");
    puts("Held Java GUI transition, release policy, retained counts and disabled action passed");return 0;
}
