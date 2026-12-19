"""DLW3 integration contracts. Geometry, animation and material bounds run separately in C."""
from pathlib import Path

root = Path("Natives")
world = (root / "DragonLivingWorld.h").read_text()
home = (root / "LauncherProfilesViewController.m").read_text()
valley = (root / "DragonValley.h").read_text()
scene = (root / "SceneDelegate.m").read_text()

assert "DLWBuildChunkFromMap(mesh,&map,row,col)" in world
assert "SCNGeometrySourceSemanticTexcoord" in world and "SCNWrapModeRepeat" in world
frame = world.split("- (void)applyFrame {")[1].split("- (void)configureQuality:")[0]
assert "DLWOffset(" in frame and "DLWCameraAt(" in frame and "DLWCloudAt(" in frame
assert "DLWBuild" not in frame and "geometryWithSources:" not in frame
assert "DLWLighting[a]" in world and "DLWLighting[b]" in world
assert "self.sunNode.light.castsShadow=quality==DLWHigh" in world

# Only the active Home may run. The completed state must also work without motion.
assert "insertSubview:world belowSubview:self.scenery" in home
assert "dragonIntroCoversHome" in home and "updateLivingWorld:active && !covered" in home
assert scene.count('postNotificationName:@"DragonIntroVisibilityChanged" object:self.window') == 2
assert "self.dragonIntroView!=nil && !self.dragonIntroRevealing" in scene
assert "note.object!=self.lobby.window" in home
reveal = home.split("- (void)dragonRevealHome:")[1].split("\n}")[0]
assert reveal.index("[self updatePan]") < reveal.index("[self.livingWorld revealTerrain]") < reveal.index("performEmote:0")
assert "if(!self.clock.valid){self.pendingRise=YES;return;}" in world
assert "if(self.pendingRise)[self revealTerrain]" in world
assert 'DLWPref(DLWModeKey,DLWDynamic,DLWClassic)==DLWDynamic && self.livingWorld' in home
assert '!UIAccessibilityIsReduceMotionEnabled())[menu addObject:@"Rever montagem do vale"]' in home
replay = world.split("- (void)revealTerrain {")[1].split("\n}")[0]
assert "self.riseTime=0" in replay and "self.elapsed=" not in replay
assert "tree.hidden=presentation!=0" in valley and "if(self.landscapePresentation==0)[self assemble]" in valley
assert "if(self.landscapePresentation==2 || self.stillFoliage)" in valley
assert "if(!visible){[self.livingWorld setAnimating:NO settle:NO];return;}" in home
assert "setAnimating:active && mode==DLWDynamic settle:settle" in home
assert "mode==DLWStatic || UIAccessibilityIsReduceMotionEnabled()" in home
assert "if(device.lowPowerModeEnabled || device.thermalState>=NSProcessInfoThermalStateSerious)quality=DLWEco" in home
assert "device.lowPowerModeEnabled" not in home.split("BOOL settle=")[1].split(";")[0]
assert "self.figure.moving=active && !covered" in home and "NSProcessInfoThermalStateCritical" in home
assert "updateLivingWorld:active && !covered && !hot" in home
assert "if(group==0 && value==DLWDynamic)[self.livingWorld revealTerrain]" in home
assert "device.thermalState>=NSProcessInfoThermalStateSerious" in home
assert "if(!self.window)[self setAnimating:NO settle:NO]" in world
assert "[self.clock invalidate];self.clock=nil;self.lastTick=0;" in world and "self.renderer.playing=NO" in world
assert "if(!wantsWorld){[self.livingWorld removeFromSuperview];self.livingWorld=nil;}" in home
print("DLW3 reveal, layering, power and lifecycle contracts passed")

actor=(root / "DragonLobby.h").read_text()
assert 'SCNShaderModifierEntryPointGeometry:DLWCanopyShader' in world
assert 'DLWFlight(' in frame and 'setValue:@(t) forKey:@"dlwSeconds"' in frame
assert 'self.flyer.hidden=presentation!=0' in valley and 'if(self.landscapePresentation==0)[self flyAcrossValley]' in valley
assert 'Chamar cachorro' in home and '[self.figure callCompanion]' in home
assert '30+arc4random_uniform(31) : 2' in actor
assert 'self.waist,@"transform",t,leans' in actor and 'self.bones[6],@"transform.rotation.x",t' in actor
assert 'self.visitStart && unit!=previousUnit' in actor
assert 'DLCycle(self.lids,@"opacity"' in actor and 'self.waist path:@"transform.scale.y"' in actor
import re
sequence=actor.split("NSArray *seconds=")[1].split("CAKeyframeAnimation *fade")[0]
tracks=re.findall(r"@\[([^\]]+)\]",sequence)
assert len(tracks)==6 and all(len(track.split(","))==21 for track in tracks)
seconds=[float(v.strip().strip("@")) for v in tracks[0].replace("@(DLWolfLoop)","18").split(",")]
assert seconds==sorted(set(seconds)) and seconds[0]==0 and seconds[-1]==18
print("DLW3 shared shader clock, flight, blink, petting and replay passed")
