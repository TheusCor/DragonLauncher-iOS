from pathlib import Path
import math,re
def read(name): return (Path("Natives")/name).read_text()
home=read('LauncherProfilesViewController.m')
sky=read('DragonValley.h')
wolf=read('DragonCompanion.h')
actor=read('DragonLobby.h')
catalog=read('DragonCatalog.h')
nav=read('LauncherNavigationController.m')
assert 'cover.bottomAnchor' in nav and 'cover=[[UIView alloc] initWithFrame:self.view.bounds]' not in nav
assert 'self.layer.mask=nil' in sky and 'owner.layer.mask=nil' in sky and 'self.revealed=YES' in sky
assert 'skyTap:' in sky and 'breath:YES' in sky and 'roll.duration' in sky
assert 'DLGrass(self.sceneIndex)' in home and '[self.lobby addSubview:self.ground]' in home
assert 'ticket==owner.gestureTicket' in actor and '[self.wolf animate:active]' in actor
assert 'self.lids' in actor and 'self.acting=YES' in actor
for src in (wolf,actor,sky):
    assert 'CADisplayLink' not in src and 'NSTimer' not in src
for a,b in re.findall(r'DLCycle\([^;]*?,@\[([^\]]+)\],\s*@\[([^\]]+)\],',wolf):
    times=[float(t.strip('@')) for t in a.split(',')]
    assert len(times)==len(b.split(',')) and times==sorted(times) and times[0]==0 and times[-1]==1
assert 'history.count>8' in home and 'account isEqualToString:[self skinKey]' in home
assert 'vc.ticket!=ticket' in catalog and 'ModpackInstallViewController' in catalog and 'project_type:' in catalog
for w,h in [(480,210),(548,308),(714,360),(794,397),(640,396)]:
    height=math.floor(min((h-94)*.85,(w*.5-134)*346/241))
    assert w/2-height*241/346>=134 and h-height-math.floor(.048*h)-44>=44
    for x in range(12):
        for y in range(5):
            assert .32+.077*y+.056*abs(x-5.5)+.035*((x*7+y*3)%4)<1.05
print('R26 scene timing, companion, catalog, skin and launch contracts passed')
