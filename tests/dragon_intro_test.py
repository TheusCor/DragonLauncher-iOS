from pathlib import Path
import hashlib
s = Path("Natives/SceneDelegate.m").read_text()
assert 'URLForResource:@"DragonIntro" withExtension:@"mp4"' in s
assert 'if (!url) return NO;' in s and 'if (dragonIntroAttempted) return NO;' in s
assert 'AVLayerVideoGravityResizeAspect' in s and 'AVAudioSessionCategoryAmbient' in s
assert 'AVPlayerItemDidPlayToEndTimeNotification' in s
assert 'AVPlayerItemFailedToPlayToEndTimeNotification' in s
assert '7 * NSEC_PER_SEC' in s and 'UIControlEventTouchUpInside' in s
assert '[self.dragonIntroPlayer pause]' in s and '.player = nil;' in s
assert '[self.dragonIntroView removeFromSuperview]' in s and 'removeObserver:' in s
assert 'if (![self startDragonIntroIfNeeded]) [self.dragonNativeGamepad start]' in s
for method in ('sceneWillResignActive:', 'sceneDidDisconnect:'):
    body = s.split(method, 1)[1].split('\n}', 1)[0]
    assert 'self.dragonSceneActive = NO;' in body and '[self finishDragonIntro]' in body
home = Path("Natives/LauncherProfilesViewController.m").read_text()
prefs = Path("Natives/LauncherPreferencesViewController.m").read_text()
route = Path("Natives/SurfaceViewController+Navigation.m").read_text()
assert '[weakSelf revealDragonHome]' in s and 'skipDragonIntro { [self revealDragonHome]; }' in s
reveal = s.split('- (void)revealDragonHome {')[1].split('- (void)finishDragonIntro {')[0]
assert 'if (!overlay || self.dragonIntroRevealing) return;' in reveal
assert 'UIAccessibilityIsReduceMotionEnabled()' in reveal and 'if (!reduced)' in reveal
assert 'overlay.alpha = 0' in reveal and 'self.dragonIntroView == overlay' in reveal
assert '.player = nil' not in reveal
assert 'postNotificationName:@"DragonHomeReveal" object:self.window' in reveal
assert 'name:@"DragonHomeReveal"' in home and 'self.view.window != note.object' in home
assert 'self.dragonHomeBody = body;' in home and 'self.dragonHomeBody.arrangedSubviews' in home
assert 'transform.translation.y' in home and 'forKey:@"dragon.home.reveal"' in home
assert 'PID: %d' not in prefs and 'AME_DETECTEDINST' not in prefs
assert 'if (![self.prefSectionsVisibility[section] boolValue]) return nil;' in prefs
assert 'self.tableView.alpha = 0.9' not in prefs and 'DragonStyleTable(self.tableView' in prefs
cells = prefs.split('cellForRowAtIndexPath:(NSIndexPath *)indexPath {')[1].split('return cell;')[0]
assert 'if (self.navigationController)' not in cells and 'DragonGlassCard()' in cells
assert 'onTintColor = DragonGlassRed()' in cells and 'self.tableView.tintColor = DragonGlassRed()' in prefs
assert 'return self.navigationController != nil;' in prefs and 'updatePreferenceChanges' in prefs
assert 'presentViewController:vc animated:YES' in route.split('- (void)actionOpenPreferences {')[1].split('}')[0]
print("R15 home reveal and shared settings theme source checks passed")
asset = Path("Natives/resources/DragonIntro.mp4")
assert asset.is_file(), "Required owner-uploaded intro missing"
if asset.exists():
    assert hashlib.sha256(asset.read_bytes()).hexdigest() == "3e7ef63cc7f8906aff7472307f548bab7af287e7bcaf5078c8bcbdaf8acd4a10", "Intro differs from owner-approved asset"
    print("Approved Dragon intro asset verified")
print("Dragon intro lifecycle and resource source checks passed")
