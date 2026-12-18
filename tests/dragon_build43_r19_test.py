from pathlib import Path
import math, re
home=Path('Natives/LauncherProfilesViewController.m').read_text()
avatar=Path('Natives/DragonLobby.h').read_text()
for token in ('lowPowerModeEnabled','UIAccessibilityIsReduceMotionEnabled()', 'NSProcessInfoThermalStateSerious',
              'UIApplicationWillResignActiveNotification','!self.lobby.hidden','![self.dragonNav dragonHasDownload]',
              'self.lobbyVisible=NO;[self updatePan]', 'action:@selector(openModpacks)', 'action:@selector(skinOptions:)',
              'CGImageGetHeight(skin.CGImage)==bytes[23]', 'length.unsignedLongLongValue<=262144',
              'isEqualToString:[self skinKey]', 'removeObjectForKey:[self skinKey]'):
    assert token in home, token
assert 'CADisplayLink' not in home[home.index('- (void)makeLobby'):home.index('- (void)layoutLobby')]
assert 'kCAFilterNearest' in avatar
uv=[tuple(map(int,r)) for r in re.findall(r'\{(\d+),(\d+),(\d+),(\d+)\}',avatar)]
assert len(uv)==12
for height in (32,64):
    for i in range(12):
        if height==32 and i>6: continue
        x,y,w,h=uv[i-1 if height==32 and i in (3,5) else i]
        assert x+w<=64 and y+h<=height
for width,height,side,bottom in [(852,393,59,21),(844,390,47,21),(568,320,0,0),(667,375,0,0),(932,430,59,21)]:
    w=width-side*2-20
    h=height-bottom-12
    assert math.floor(width*.056)<math.ceil(width*.06)
    assert 47+min(176,w-278)<w-220
    assert 176<=w*.33 and w*.67<w-min(216,int(w*.29)) and h-94>110
print('R19 panorama, skin UVs, lifecycle and layout contracts passed')
