"""DLW4 integration contracts. Geometry, animation and material bounds run separately in C."""
from pathlib import Path

root = Path("Natives")
world = (root / "DragonLivingWorld.h").read_text()
home = (root / "LauncherProfilesViewController.m").read_text()
valley = (root / "DragonValley.h").read_text()
scene = (root / "SceneDelegate.m").read_text()

assert "DLWBuildTerrain(mesh,&map,row,col,false)" in world
assert "SCNGeometrySourceSemanticTexcoord" in world and "SCNWrapModeRepeat" in world
frame = world.split("- (void)applyFrame {")[1].split("- (void)configureQuality:")[0]
assert "DLWRise(" in frame and "DLWCameraAt(" in frame and "DLWCloudAt(" in frame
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
assert 'DLWModeKey' not in home and 'openLivingWorldOptions' not in home
assert 'replayValley:' not in home and 'numberOfTapsRequired=2' not in home
assert '[self.scenery addGestureRecognizer:sky]' in home
assert 'tapSky:[tap locationInView:self.livingWorld]' in home
assert home.count('[self.livingWorld revealTerrain]') == 1
tap = world.split('- (void)tapSky:(CGPoint)point {')[1].split('\n}')[0]
assert 'self.lastBreath=self.elapsed' in tap and 'revealTerrain' not in tap
assert 'flightStart' not in world and 'DLWFlightVisible(t)' in frame
assert frame.index('if(!body.hidden)') < frame.index('DLWFlight(')
replay = world.split("- (void)revealTerrain {")[1].split("\n}")[0]
assert "self.riseTime=0" in replay and "self.elapsed=" not in replay
assert "tree.hidden=presentation!=0" in valley and "if(self.landscapePresentation==0)[self assemble]" in valley
assert "if(self.landscapePresentation==2 || self.stillFoliage)" in valley
assert 'if(!visible){' in home and '[self.livingWorld setAnimating:NO settle:NO];return;' in home
assert 'setAnimating:active settle:settle' in home
assert 'BOOL settle=UIAccessibilityIsReduceMotionEnabled() || device.thermalState>=NSProcessInfoThermalStateCritical' in home
assert 'device.lowPowerModeEnabled?DLWEco:DLWBalanced' in home
assert 'self.figure.moving=active && !covered' in home
assert 'device.thermalState>=NSProcessInfoThermalStateSerious)quality=DLWCool' in home
assert 'DLWCool?10:' in world and 'if(!self.window)[self setAnimating:NO settle:NO]' in world
assert '[self.clock invalidate];self.clock=nil;self.lastTick=0;' in world and 'self.renderer.playing=NO' in world
assert 'landscapeCarousel' not in home and 'DragonHomeSunset' not in home and 'DLWClassic' not in world
assert '#ifdef DRAGON_LEGACY_VALLEY_FIXTURE' in valley
assert 'DLWCivilPhase(' in world and 'NSCalendar.autoupdatingCurrentCalendar' in home
assert 'UIApplicationSignificantTimeChangeNotification' in home and 'NSSystemTimeZoneDidChangeNotification' in home
assert 'self.renderer.alpha=DLWRevealAlpha(rise)' in world and 'self.renderer setNeedsDisplay' in world
print("DLW4 reveal, layering, power and lifecycle contracts passed")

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
assert len(tracks)==6 and all(len(track.split(","))==54 for track in tracks)
seconds=[float(v.strip().strip("@")) for v in tracks[0].replace("@(DLWolfLoop)","18").split(",")]
assert seconds==sorted(set(seconds)) and seconds[0]==0 and seconds[-1]==18
print("DLW4 shared shader clock, flight, blink, petting and tap isolation passed")

assert 'blendOutPose' in actor and 'CATransaction setCompletionBlock:' in actor
assert 'CGContextDrawRadialGradient' in actor and 'if(self.slimArms && !legacy)bone.w=3' in actor
assert 'self.rows.count==6' in home and 'layoutEmotesInRect:' in home and 'emoteIllustration:' in home
assert 'self.skinButton.hidden=!key' in home and 'LocalAuthenticator.class' in home
assert 'MicrosoftAuthenticator.class' in home and 'home.figure.slimArms=result.slim' in home
assert home.index('[self reloadAccountSkin:uuid]')<home.index('NSData *data=[NSUserDefaults.standardUserDefaults dataForKey:key]')
auth=(root/'DragonAccountSkin.h').read_text()
assert 'sessionserver.mojang.com/session/minecraft/profile/' in auth and 'https://textures.minecraft.net/texture/' in auth
assert 'DragonSkinUUID(payload[@"profileId"])' in auth and 'completionHandler(nil)' in auth
assert 'data.length > 262144 - self.body.length' in auth and 'Authorization' not in auth
assert 'self.accountSkinCache.countLimit=8' in home and 'home.skinGeneration!=ticket' in home
print('DLW4 emotes, skin isolation, real time and terrain passed')
