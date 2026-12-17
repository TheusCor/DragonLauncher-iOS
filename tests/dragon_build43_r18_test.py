from pathlib import Path
import plistlib
p=Path('Natives')
info=plistlib.loads((p/'Info.plist').read_bytes())
assert set(info['UISupportedInterfaceOrientations'])=={'UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'}
home=(p/'LauncherProfilesViewController.m').read_text()
nav=(p/'LauncherNavigationController.m').read_text()
menu=(p/'LauncherMenuViewController.m').read_text()
avatar=(p/'DragonLobby.h').read_text()
assert 'if(self.lobby)' in home and 'self.classicScroll.hidden=!self.lobby.hidden' in home
for action in ['openProfiles','openSettings','openControls','openNews','chooseProfile:','play:','showGestures:']:
    assert 'action:@selector('+action+')' in home
assert 'dragonReturnHome { [self openDragonPage:0]; }' in menu
assert 'dragon.lobby.account' in menu and 'self.start.enabled=self.playButton.enabled' in home
assert 'if(self.dragonLoading)return NO' in nav and '[self showDragonLoading];' in nav
assert 'self.dragonLoadingProgress.observedProgress=self.task.progress' in nav
assert 'if(enabled)[self hideDragonLoading]' in nav and 'if (!progress.finished) return;\n        [self hideDragonLoading]' in nav
assert 'UIAccessibilityIsReduceMotionEnabled()' in avatar and 'CADisplayLink' not in avatar
for width,height,left,right,bottom in [(852,393,59,59,21),(844,390,47,47,21),(568,320,0,0,0),(667,375,0,0,0),(932,430,59,59,21)]:
    w=width-left-right-20
    h=height-bottom-12
    assert 144<=.33*w and w*.67<=w-min(264,int(w*.325))
    assert h-130>44 and w-194>47+min(200,w-255)
print('R18 landscape, navigation, avatar and loading contracts passed')
