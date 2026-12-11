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
    assert(DragonLayerResolve(69,0)==69&&DragonLayerResolve(69,70)==70);
    assert(DragonLayerSupports(GLFW_GAMEPAD_BUTTON_A)&&DragonLayerSupports(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER));
    assert(!DragonLayerSupports(GLFW_GAMEPAD_BUTTON_GUIDE)&&!DragonLayerSupports(GLFW_GAMEPAD_BUTTON_BACK)&&!DragonLayerSupports(GLFW_GAMEPAD_BUTTON_START));
    assert(DragonLayerModifierValid(GLFW_KEY_LEFT_CONTROL)&&DragonLayerModifierValid(GLFW_KEY_LEFT_SHIFT)&&DragonLayerModifierValid(GLFW_KEY_LEFT_ALT));
    assert(!DragonLayerModifierValid(GLFW_KEY_C)&&!DragonLayerModifierValid(-4));
    puts("Layer tap/hold, dual shoulders, inheritance, modifier validation and context reset passed");return 0;
}
