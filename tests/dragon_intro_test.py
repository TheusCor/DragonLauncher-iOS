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
asset = Path("Natives/resources/DragonIntro.mp4")
assert asset.is_file(), "Required owner-uploaded intro missing"
if asset.exists():
    assert hashlib.sha256(asset.read_bytes()).hexdigest() == "3e7ef63cc7f8906aff7472307f548bab7af287e7bcaf5078c8bcbdaf8acd4a10", "Intro differs from owner-approved asset"
    print("Approved Dragon intro asset verified")
print("Dragon intro lifecycle and resource source checks passed")
