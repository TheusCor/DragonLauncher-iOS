from pathlib import Path
import re
menu=Path('Natives/LauncherMenuViewController.m').read_text()
home=Path('Natives/LauncherProfilesViewController.m').read_text()
route=menu.split('- (void)openDragonPage:')[1].split('\n}')[0]
assert route.index('[self loadViewIfNeeded]') < route.index('self.options.count') < route.index('[self activateRoute:index]')
direct=home.split('- (void)openDragonPage:')[1].split('\n}')[0]
assert direct.index('columns.count>1') < direct.index('columns[1]==nav') < direct.index('[menu openDragonPage:page]') < direct.index('if(nav.topViewController!=self)return') < direct.index('pushViewController:destination')
for i,vc in enumerate(re.findall(r'LauncherMenuCustomItem vcClass:(\w+).class',menu)[1:5],1):
    assert f'case {i}: destination=[{vc} new]' in direct
assert 'case 4: destination=[DragonControlsViewController new]' in direct
assert 'panel.userInteractionEnabled=NO' in home and 'slot=labels?104:50' in home
for w in range(480,1025):
    slot=104 if w>=640 else 50
    left=(w-3*slot)//2
    assert left>=48 and left+slot*3<=w-88
    assert w-min(216,int(w*.29))>w*.67 and w*.33>132
    for h in (210,308,354,360,397):
        actor=int(min(h-94,w*.34*346/208)*.85)
        assert h-actor-44>=48 and h-118>48
print('R24 cold menu, visible stack fallback, route targets and landscape layout contracts passed')
