from pathlib import Path
import sys,re
sys.path.insert(0,'scripts')
from dragon_avatar import paint
from dragon_home_landscapes import render_home_landscape
skin=paint()
assert skin.size==(64,64) and skin.mode=='RGBA'
home=Path('Natives/LauncherProfilesViewController.m').read_text()
avatar=Path('Natives/DragonLobby.h').read_text()
rig=Path('Natives/DragonRig.inc').read_text()
bones=[list(map(int,re.findall(r'-?\d+',row))) for row in rig.splitlines()[1:]]
assert len(bones)==6
assert 'CATransformLayer' in avatar and 'self.figure.moving=active' in home
assert 'removeAllAnimations' in avatar and 'self.figure.moving=NO' in home
uv=[tuple(map(int,r)) for r in re.findall(r'\{(\d+),(\d+),(\d+),(\d+)\}',avatar)]
for i,(x,p,c,w,h,d) in enumerate(bones):
    assert 0<=p+c-h/2<p+c+h/2<=32 and abs(x)+w/2<=8
    for n in [i,i+6]:
        u,v,W,H=uv[n]
        assert (w,h)==(W,H)
        for X,Y,a,b in [(u,v,w,h),(u+w+d,v,w,h),(u-d,v,d,h),(u+w,v,d,h),(u,v-d,w,d),(u+w,v-d,w,d)]:
            assert 0<=X<X+a<=64 and 0<=Y<Y+b<=64
            alpha=skin.crop((X,Y,X+a,Y+b)).getchannel('A').getextrema()
            assert alpha==((255,255) if n<6 else (0,0))
for theme in ['sunset','night','forest']:
    assert render_home_landscape(theme).size==(1000,540)
print('R20 Blender dimensions, UV coverage, skin, lifecycle and artwork passed')
