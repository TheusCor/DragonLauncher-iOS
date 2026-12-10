#include "../Natives/input/DragonLegacyKeys.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    assert(DragonLegacyKeyToGLFW(17)==87);assert(DragonLegacyKeyToGLFW(30)==65);
    assert(DragonLegacyKeyToGLFW(29)==341);assert(DragonLegacyKeyToGLFW(42)==340);
    assert(DragonLegacyKeyToGLFW(50)==77);assert(DragonLegacyKeyToGLFW(48)==66);
    assert(DragonLegacyKeyToGLFW(200)==265);assert(DragonLegacyKeyToGLFW(208)==264);
    assert(DragonLegacyKeyToGLFW(-100)==-100);assert(DragonLegacyKeyToGLFW(-99)==-99);
    assert(DragonLegacyKeyToGLFW(0)==0);assert(DragonLegacyKeyToGLFW(999)==0);assert(DragonLegacyKeyToGLFW(-101)==0);
    puts("Dragon legacy binding conversion passed");return 0;
}
