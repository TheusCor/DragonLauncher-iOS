from pathlib import Path
import re,sys
sys.path.insert(0,'scripts')
from dragon_valley import valley,highlights,branch,Image
strip=highlights()
assert strip.crop((0,0,40,130)).tobytes()==strip.crop((0,64,40,194)).tobytes()
for theme in ['night','sunset','forest']:
    src=Image.open('branding/valley-'+theme+'.jpg')
    img=valley(src,theme)
    assert img.size==(1000,540)
    assert img.getpixel((682,210))[2]>img.getpixel((682,210))[0]
    for side in (0,1):
        leaves=branch(theme,side)
        assert leaves.size==(256,188) and leaves.getchannel('A').getextrema()==(0,245)
for w,h in ((852,393),(568,320),(932,430),(667,375)):
    zoom=max(1.12*w/1000,h/540)
    assert 209*zoom+w*.056<w/2 and 96*zoom<h/2
header=Path('Natives/DragonValley.h').read_text()
home=Path('Natives/LauncherProfilesViewController.m').read_text()
menu=Path('Natives/LauncherMenuViewController.m').read_text()
assert len(re.findall(r'\{\d+,\d+,\d+,\d+,\d+\}',header))==63
assert 'CIExposureAdjust' in header and 'CIVignette' in header
world=Path('Natives/DragonLivingWorld.h').read_text()
assert 'DLWWind(' in world and 'for(SCNNode *tree in self.trees)' in world
assert 'setAnimating:active' in home and 'setAnimating:NO' in home and 'CADisplayLink' not in header
assert 'DragonNamePlate(name)' in home and menu.count('DragonLobbyAccountChanged')==2
print('R22 water loop, viewport, leaves, shader, nick and motion guards passed')
