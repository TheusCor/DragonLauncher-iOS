from pathlib import Path
import re,sys
sys.path.insert(0,'scripts')
from dragon_valley import Image,forest_layers
p=Path('Natives')
home=(p/'LauncherProfilesViewController.m').read_text()
menu=(p/'LauncherMenuViewController.m').read_text()
avatar=(p/'DragonLobby.h').read_text()
sky=(p/'DragonValley.h').read_text()
assert all(s not in home for s in ['toggleLobby','detailButton','showDetailsPage','exitDetails'])
actions=re.findall(r'\[self lobbyButton:.*?action:@selector\((\w+:?)\)',home)
assert len(actions)==len(set(actions))==10
assert 'openLivingWorldOptions' not in actions and 'sceneButton' not in home
for action in actions:
    assert '- (void)'+action in home
for index,action in enumerate(['openProfiles','openSettings','openNews','openControls'],1):
    assert 'openDragonPage:'+str(index) in home.split('- (void)'+action+' {')[-1].split('}')[0]
assert 'visibleViewController' in menu and '[presenter presentViewController:vc' in menu
assert 'UIHoverGestureRecognizer' in home and 'lookAt:' in avatar and 'transform.scale.y' in avatar
assert 'self.bones[i+4]' in avatar and 'kind==4' in avatar and 'Olhar ao redor' in home
for h,w in [(360,714),(308,548),(354,730),(397,794)]:
    height=int(min(h-94,w*.34*346/208)*.85)
    assert h-height-44>=44 and .33*w>132 and .33*w>min(216,w*.29)
for theme in ('night','sunset','forest'):
    image,layers=forest_layers(Image.open('branding/valley-'+theme+'.jpg'),theme)
    assert len(layers)==4
    for i,layer in enumerate(layers):
        x,y,right,bottom=layer.getbbox()
        assert i%2*500<=x<right<=i%2*500+500 and 112<=y<bottom<=418
        assert not layer.crop((669,176,709,306)).getbbox()
assert 'self.crowns[i] addAnimation:rustle' in sky
print('R23 tree masks, gestures, routing, dimensions and emote contracts passed')
