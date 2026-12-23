"""Compile the shipping clock and check UI bindings against its active-time semantics."""
import os
from pathlib import Path
import subprocess
import tempfile

with tempfile.TemporaryDirectory() as tmp:
    exe = Path(tmp) / "guide"
    subprocess.run([os.environ.get("CC", "cc"), "-std=c11", "-Wall", "-Wextra", "-Werror",
                    "-x", "c", "-", "-o", str(exe)], check=True, text=True, input=r"""
#include "Natives/DragonGuide.h"
#include <assert.h>
#include <math.h>
int main(void) {
    for(int ms=1; ms<=360000; ms++){
        double remaining=ms/1000.0;
        assert(DragonGuidePhase(remaining)==1+(360000-ms)/60000);
        assert(DragonGuideSeconds(remaining)==1+((ms-1)%60000)/1000);
    }
    assert(DragonGuidePhase(0)==6 && DragonGuideSeconds(0)==0);
    assert(DragonGuideSeconds(-.1)==0 && DragonGuideSeconds(NAN)==0);
    assert(DragonGuideSeconds(361)==60 && DragonGuidePhase(361)==1);
    double remaining=360;
    int buckets[6]={0};
    for(int i=0;remaining>0;i++){
        if(i==110)continue; // no time deducted on pause
        buckets[DragonGuidePhase(remaining)-1]++;
        remaining-=1.015;
    }
    for(int i=0;i<6;i++)assert(buckets[i]>=59 && buckets[i]<=60);
    return 0;
}
""")
    subprocess.run([str(exe)], check=True)

nav = Path("Natives/SurfaceViewController+Navigation.m").read_text()
ui = Path("Natives/SurfaceViewController.m").read_text()
assert nav.count('Teste guiado · 6 min') == 2
assert '@"guided":@360' in nav and '[owner dragonReportDuration:360];' in nav
assert nav.count('DragonSetProbe(!DragonProbeEnabled())') == 2
assert 'DragonProbeLaunched()' in nav and 'Sem sonda nesta partida' in nav
assert 'guide.userInteractionEnabled=NO' in ui and 'guide.hidden=YES' in ui
guide = ui.split('- (void)dragonUpdateGuide {')[1].split('\n}')[0]
assert '!session.guided || !session.running || !session.recording' in guide
assert 'DragonGuidePhase(session.remaining)' in guide
assert 'DragonGuideSeconds(session.remaining)' in guide
assert guide.split('steps=@[')[1].split('];')[0].count('@"') == 6
tick = ui.split('- (void)dragonTickPerformance {')[1].split('\n}')[0]
assert tick.index('[self.dragonProfiler resume]') < tick.index('[self dragonUpdateGuide]')
assert tick.index('[self.dragonProfiler collect:') < tick.rindex('[self dragonUpdateGuide]') < tick.index('_dragonProfiler.samples.count%2')
assert 'self.dragonGuideLabel.hidden=YES;' in ui.split('- (void)dragonStopPerformance {')[1].split('\n}')[0]
print("P10 guided clock, six instructions, pause, economy and input paths passed")
