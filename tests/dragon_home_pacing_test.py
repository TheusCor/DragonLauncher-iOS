"""Guard the Home's sole animation driver and its separation from gameplay."""
from pathlib import Path
import re

world = Path('Natives/DragonLivingWorld.h').read_text()
home = Path('Natives/LauncherProfilesViewController.m').read_text()
assert 'NSTimer' not in world, 'independent Home timer can run out of phase with presentation'
assert world.count('displayLinkWithTarget:') == 1
assert 'link.targetTimestamp' in world and 'NSRunLoopCommonModes' in world
assert 'weak) DragonLivingWorld *world' in world
assert 'link!=self.link' in world and 'world.clock!=self' in world
assert 'self.link=nil' in world and '[link invalidate]' in world
assert 'if(self.clock.valid)return;' in world and '[_clock invalidate]' in world
assert 'link.preferredFramesPerSecond=self.renderer.preferredFramesPerSecond' in world
assert 'if(!world.window || world.hidden)' in world
assert all(v == 'NO' for v in re.findall(r'\.(?:rendersContinuously|playing)\s*=\s*([^;]+);', world))
assert 'self.renderer setNeedsDisplay' in world
assert 'DLWFrameDelta(' in world and 'DLWUpdateRise(' in world
assert 'tree.position' not in world.split('- (void)applyFrame {')[1].split('- (void)configureQuality:')[0]
for code in [home, world]:
    assert 'DragonProfiler' not in code and 'DragonCaptureSetActive(' not in code
print('Home display link, ownership, frame work and gameplay isolation passed')
