"""Compile the controller's production A-button hold state and check native wiring."""
import os
from pathlib import Path
import subprocess
import tempfile
with tempfile.TemporaryDirectory() as t:
    exe=Path(t)/'hold'
    subprocess.run([os.environ.get("CC","cc"),"-std=c11","-Wall","-Wextra","-Werror",
                    "-x","c","-","-o",str(exe)],input=r"""
#include "Natives/input/DragonPerfMenu.h"
#include <assert.h>
int main(void) {
    DragonPerfHold h={0};
    assert(DragonPerfAdvance(&h,true,true,0)==DragonPerfIgnore);
    DragonPerfBegin(&h,1);
    assert(DragonPerfAdvance(&h,true,false,1.44)==DragonPerfIgnore);
    assert(DragonPerfAdvance(&h,true,true,1.44)==DragonPerfToggle);
    assert(DragonPerfAdvance(&h,true,true,1.65)==DragonPerfIgnore);
    DragonPerfBegin(&h,2);
    assert(DragonPerfAdvance(&h,true,false,2.45)==DragonPerfOpen);
    assert(DragonPerfAdvance(&h,true,true,2.46)==DragonPerfIgnore);
    DragonPerfBegin(&h,3);
    assert(DragonPerfAdvance(&h,true,true,3.7)==DragonPerfOpen);
    DragonPerfBegin(&h,4);
    assert(DragonPerfAdvance(&h,false,false,4.3)==DragonPerfIgnore);
    assert(DragonPerfAdvance(&h,true,true,4.6)==DragonPerfIgnore);
    return 0;
}
""",text=True,check=True)
    subprocess.run([str(exe)],check=True)
nav=Path('Natives/SurfaceViewController+Navigation.m').read_text()
ctrl=Path('Natives/input/ControllerInput.m').read_text()
assert 'perfHold.pending=false;' in ctrl.split('+ (void)resetForContext:')[1].split('\n}')[0]
assert 'inputContext==3 && perfHold.pending' in ctrl and 'resolvePerfHold:YES' in ctrl
assert 'dragonPerfFocused])DragonPerfBegin' in ctrl and 'dragonPerfBack' in ctrl
assert 'GLFW_GAMEPAD_BUTTON_X && (vc.dragonPerfPage' in ctrl
assert nav.index('if(self.dragonPerfPage){[self dragonPerformPerfAction:') < nav.index('[self didSelectMenuItem:[@[')
for title in ('Estabilidade · 4 min','Comparar monitor · 4 min','Medir 2 minutos','Medir 20 minutos','Limite térmico 45/30'):
    assert nav.count(title)==2
assert nav.count('DragonSetPointerDiameter(')==2
assert '@"stable":@241' in nav and 'dragonReportDuration:241' in nav
print('P9 controller hold, cancel, release, navigation and touch parity passed')
