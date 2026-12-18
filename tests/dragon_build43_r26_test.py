from pathlib import Path
import math,os,re,subprocess,tempfile
def read(name): return (Path("Natives")/name).read_text()
home=read('LauncherProfilesViewController.m')
sky=read('DragonValley.h')
wolf=read('DragonCompanion.h')
actor=read('DragonLobby.h')
catalog=read('DragonCatalog.h')
nav=read('LauncherNavigationController.m')
assert 'cover.bottomAnchor' in nav and 'cover=[[UIView alloc] initWithFrame:self.view.bounds]' not in nav
assert 'self.layer.mask=' not in sky and 'self.terrainArt.mask=nil' in sky and 'self.revealed=YES' in sky
assert 'owner.chunkReveal==chunks' in sky and 'UIAccessibilityIsReduceMotionEnabled()' in sky
assert 'insertSublayer:chunks above:self.terrainArt' in sky and 'transform.scale.y' in sky
assert 'skyTap:' in sky and 'breath:YES' in sky and 'tilt.duration' in sky
assert 'DLGrass(self.sceneIndex)' in home and '[self.lobby addSubview:self.ground]' in home
assert 'ticket==owner.gestureTicket' in actor and '[self.wolf animate:active at:start]' in actor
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
print('R26 scene timing, companion, catalog, skin and launch contracts passed')

# Extract the two production segments, and require continuous tangent and forward motion.
f=sky.split('- (void)flyAcrossValley {',1)[1].split('- (instancetype)initWithFrame:',1)[0]
coords=[tuple(map(float,p)) for p in re.findall(r'CGPointMake\((-?[\d.]+),(-?[\d.]+)\)',f)]
assert len(coords)==7
start,end1,c1,c2,end2,c3,c4=coords
assert start[0]<0 and end2[0]>1000
assert start[0]<c1[0]<c2[0]<end1[0]<c3[0]<c4[0]<end2[0]
assert tuple(a-b for a,b in zip(end1,c2))==tuple(a-b for a,b in zip(c3,end1))
assert 'kCAAnimationRotateAuto' in f and '2*M_PI' not in f
assert 'DLWolfTravelValues(self.root.transform.m11),DLWolfLoop,start)' in actor

# Compile and exercise the exact native math in isolation; UIKit is not needed.
travel=re.search(r'DLWolfTravel=(\d+);',wolf).group(1)
foot=re.search(r'static void DLWolfFoot\([^\n]+\n.*?\n}',wolf,re.S).group()
program='#include <math.h>\n#include <assert.h>\n#ifndef M_PI\n#define M_PI 3.14159265358979323846\n#endif\n'
program+=f'static const double DLWolfTravel={travel};\n'+foot
program+=r'''
int main(void) {
    for(int pair=0;pair<2;pair++) {
        double previous=0;
        for(int step=0;step<4;step++) {
            double fixed=0;
            for(int sample=0;sample<=32;sample++){
                double u=sample/32.,z,y;
                DLWolfFoot(pair,step,u,&z,&y);
                double paw=z+DLWolfTravel*(step+u)*.25;
                if(sample==0)assert(fabs(paw-previous)<1e-9);
                assert(paw>=previous-1e-9);
                if((step&1)!=pair){
                    if(sample==0)fixed=paw;
                    assert(fabs(paw-fixed)<1e-9 && y==0);
                } else if(sample>0 && sample<32) assert(y<0);
                if(sample==0 || sample==32)assert(fabs(y)<1e-9);
                previous=paw;
            }
        }
        assert(fabs(previous-DLWolfTravel)<1e-9);
    }
}
'''
with tempfile.TemporaryDirectory() as d:
    source=Path(d)/'gait.c'
    binary=Path(d)/'gait'
    source.write_text(program)
    subprocess.run([os.environ.get('CC','cc'),'-std=c11','-Wall','-Wextra','-Werror',str(source),'-lm','-o',str(binary)],check=True)
    subprocess.run([str(binary)],check=True)
print('Dragon flight tangent and native wolf foot-contact checks passed')
assert "visitTicket" in actor and "owner.visitTicket!=ticket" in actor
assert "self.wolf.body.hidden" in actor and "arc4random_uniform(31)" in actor
assert "owner.moving" in actor and "owner.acting" in actor
print("R27 idle visit lifecycle contracts passed")

# Compile the production chunk timing and crop mapping independently of UIKit.
chunk_program = r'''
#include <assert.h>
#include <math.h>
#include "DragonChunkReveal.h"
int main(void) {
    const double widths[]={390,844,548}, heights[]={640,390,308};
    for(int i=0;i<3;i++) {
        const double w=widths[i], h=heights[i], zoom=fmax(w/1000.,h/540.);
        const double horizon=h*DLChunkHorizon;
        const double dx=w/DLChunkCols, dy=(h-horizon)/DLChunkRows;
        assert(fabs(horizon+dy*DLChunkRows-h)<1e-9);
        for(int y=0;y<DLChunkRows;y++)for(int x=0;x<DLChunkCols;x++) {
            const double t=DLChunkDelay(x,y);
            assert(t>=0 && t+DLChunkDuration<.81);
            if(y)assert(t>DLChunkDelay(x,y-1));
            const double left=DLChunkTexture(dx*x,w,1000*zoom);
            const double top=DLChunkTexture(horizon+dy*y,h,540*zoom);
            assert(left>=-1e-9 && left+dx/(1000*zoom)<=1+1e-9);
            assert(top>=-1e-9 && top+dy/(540*zoom)<=1+1e-9);
        }
    }
    assert(DLChunkDelay(0,0)>DLChunkDelay(DLChunkCols/2,0));
}
'''
with tempfile.TemporaryDirectory() as d:
    source, binary = Path(d)/'chunks.c', Path(d)/'chunks'
    source.write_text(chunk_program)
    subprocess.run([os.environ.get('CC','cc'),'-std=c11','-Wall','-Wextra','-Werror',
                    '-I',str(Path('Natives').resolve()),str(source),'-lm','-o',str(binary)],check=True)
    subprocess.run([str(binary)],check=True)
print('Dragon chunk timing and portrait/landscape crop contracts passed')
