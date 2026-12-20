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
assert 'self.layer.mask=nil' in sky and 'owner.layer.mask=nil' in sky and 'self.revealed=YES' in sky
assert 'skyTap:' in sky and 'breath:YES' in sky and 'tilt.duration' in sky
world=read('DragonLivingWorld.h')
assert 'DLWMeadow(mesh)' in world and '[_cameraNode addChildNode:_meadow]' in world
assert 'self.livingWorld.contact=self.groundContact' in home and 'DLGrass(' not in home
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
    for x in range(12):
        for y in range(5):
            assert .32+.077*y+.056*abs(x-5.5)+.035*((x*7+y*3)%4)<1.05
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

# Retain the R27 diagonal walk as a regression fixture. R28 uses baked running tracks.
wolf=r'''static const double DLWolfLoop=18,DLWolfTravel=44;
static void DLWolfFoot(int pair,int step,double u,double *z,double *y) {
    const double targets[]={.375,.625,1,1};
    int last=(step&1)==pair?step-2:step-1;
    double foot=last<0?0:targets[last];
    *y=0;
    if((step&1)==pair){
        double ease=u*u*(3-2*u);
        foot+=(targets[step]-foot)*ease;
        *y=-8*sin(M_PI*u);
    }
    *z=(foot-(step+u)*.25)*DLWolfTravel;
}
'''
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

# Exercise the R28 production path, including the rig after quantization.
import base64, struct
rig=read('DragonWolf.inc')
native=read('DragonCompanion.h')
assert 'DLCube(' not in native and 'DLWolfTracks[i]' in native
assert '[self.frontSkin addSublayer:self.lids]' in actor
assert 'self.lids.zPosition' not in actor and 'face.edgeAntialiasingMask=0' in actor
assert '[_wolf.body insertSublayer:_wolfShade' in actor
assert 'DLWolfDistance(i/30.)' in native
code=native[native.index('static const double DLWolfLoop'):native.index('static NSArray *DLWolfTravelTimes')]
with tempfile.TemporaryDirectory() as d:
    source=Path(d)/'run.c'
    source.write_text('#include <math.h>\n#include <assert.h>\n'+code+r"""
int main(void) {
    assert(DLWolfTime(360)==DLWolfLoop);
    assert(DLWolfDistance(0)==0);
    for(int i=1;i<=360;i++){
        assert(DLWolfTime(i)>DLWolfTime(i-1));
        double t=i/30.;
        assert(DLWolfDistance(t)>=DLWolfDistance(t-1./30)-1e-8);
        if(t>=2.32)assert(fabs(DLWolfDistance(t)-60.8)<1e-7);
    }
}
""")
    binary=Path(d)/'run'
    subprocess.run([os.environ.get('CC','cc'),'-std=c11','-Wall','-Wextra','-Werror',str(source),'-lm','-o',str(binary)],check=True)
    subprocess.run([str(binary)],check=True)
tiles=[list(map(float,s.strip('{},').split(','))) for s in rig.splitlines() if s.startswith('{')]
assert len(tiles)==89
for joint,u,v,w,h,sx,sy,*matrix in tiles:
    assert 0<=joint<14 and min(w,h,sx,sy)>0
    assert 0<=u<=64-w and 0<=v<=64-h and len(matrix)==12
    for j in (3,6,9):assert abs(math.hypot(*matrix[j:j+3])-1)<.001
png=base64.b64decode(re.search(r'DLWolfPNG=@"([^"]+)"',rig)[1],validate=True)
assert struct.unpack('>II',png[16:24])==(64,64)
tracks={}
for blob,label in re.findall(r'@"([^"]+)", // ([\w.]+)',rig):
    keys=list(struct.iter_unpack('<13h',base64.b64decode(blob,validate=True)))
    assert keys[0][0]==0 and keys[-1][0]==360
    assert all(a[0]<b[0] for a,b in zip(keys,keys[1:]))
    tracks[label]=keys
assert len(tracks)==14 and tracks['Ear.L']!=tracks['Ear.R']
for part in ('PawFore.L','PawFore.R','PawHind.L','PawHind.R'):
    keys=tracks[part]
    assert max(x[8] for x in keys)-min(x[8] for x in keys)>1024
    assert all(x[1:]==keys[-1][1:] for x in keys if x[0]>=90)
    assert abs(keys[-1][8]/1024+1.48*.845)<.002
print('R28 run, planted paws, UV, ears and face-layer checks passed')
