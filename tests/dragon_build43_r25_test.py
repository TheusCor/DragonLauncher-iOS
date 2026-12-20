from pathlib import Path
p=Path('Natives')
home=(p/'LauncherProfilesViewController.m').read_text()
nav=(p/'LauncherNavigationController.m').read_text()
pad=(p/'input/DragonNativeGamepad.m').read_text()
valley=(p/'DragonValley.h').read_text()
back=pad.split('- (void)back:')[1].split('- (void)tick')[0]
assert back.index('dragonGamepadBack')<back.index('dragonBackToLobby')<back.index('popViewControllerAnimated')
assert 'modal.modalInPresentation' in back
pages=nav.split('- (BOOL)dragonIsLandingPage:')[1].split('- (BOOL)dragonBackToLobby')[0]
for name in ['LauncherProfiles','LauncherPreferences','LauncherNews','DragonControls']:
    assert name+'ViewController.class' in pages
assert 'dragonNavigateToTab:DragonTabHome' in nav and 'popToRootViewControllerAnimated:' in nav
assert 'dragonRestorePhoneNavigation' in nav and 'setNavigationBarHidden:NO' in nav
for method in ['skinOptions:', 'showGestures:', 'chooseProfile:']:
    body=home.split('- (void)'+method)[-1].split('\n}')[0]
    assert 'presentChoices:' in body and 'UIAlertController' not in body
assert 'dragonGamepadForceSelection' in home and 'dragon.lobby.choices' in pad
for height in [210,268,308,360,396]:
    for count in [0,2,5,50]:
        h=min(100+48*count,height-12)
        assert (h-100)+40<h-54 and h-54+44<h
assert 'UISceneDidActivateNotification' in home and 'NSProcessInfoThermalStateSerious)quality=DLWCool' in home
assert valley.index('[self buildSkyDragon]')<valley.index('[_world addSublayer:channel]')
assert 'removeAnimationForKey:@"pass"' in valley and 'flight.duration=38' in valley
assert 'CADisplayLink' not in valley and 'NSTimer' not in valley
print('R25 home return, modal choices, scene activation and dragon animation contracts passed')
