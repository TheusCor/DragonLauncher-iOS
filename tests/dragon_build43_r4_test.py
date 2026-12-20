from pathlib import Path
import re
c=Path("Natives/input/ControllerInput.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
n=Path("Natives/SurfaceViewController+Navigation.m").read_text()
s=Path("Natives/SurfaceViewController.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
assert "DragonLayerMayRetain(inputContext,next" in c and "[self resetForContext:context]" in c
assert "[self resetForContext:0]" in c and "pendingLeadActions removeAllObjects" in c
assert "buttonBindings addEntriesFromDictionary:keep" in c and "buttonModifiers addEntriesFromDictionary:keepModifiers" in c
assert "DragonLayerRetainedCount" in c and "modifiers.reverseObjectEnumerator" in c
assert "DragonLayerResolve(key,assigned!=nil,assigned.intValue)" in c
assert "DragonLayerResolve(key,true,assigned.intValue)" in c
assert "if(key==GLFW_KEY_UNKNOWN)return;" in c
assert 'if(disabled)key=@(GLFW_KEY_UNKNOWN);' in c
assert 'pendingLeadActions[code]=@(CACurrentMediaTime()+.075)' in c
assert 'inputContext==2&&key==DragonGamepadKeyboard' in c and 'dragonToggleGamepadKeyboard' in s
assert 'GLFW_GAMEPAD_BUTTON_DPAD_LEFT):[self catalogKey:@[@"drop"]' in e
assert 'GLFW_GAMEPAD_BUTTON_DPAD_RIGHT):[self catalogKey:@[@"toggleperspective"]' in e
assert '@"mission system screen"' in e and '@"story system"' in e
assert '@"gui.xaero_new_waypoint"' in e and '@"disabled":@YES' in e
assert 'DragonResolveModBinding(catalog,@"key.inventory")' in e and '@"2nd fn"' in e
assert 'DGMakeLayerPicker' in e and 'editVisualButton:' in e and 'DragonGuideMakeLayout' in e
assert 'return section==3?2:section?0:4;' in e and 'DragonGuideStepPage' in e
assert 'NSUUID.UUID.UUIDString' in e and 'NSDataWritingAtomic' in e and '[self.baseline isEqual:[self snapshot]]' in e
assert 'dragonGuideBindingForButton:' in e and 'holdAcrossMenu' in e
# Historical R4 behavior must remain covered without pinning the current revision.
# The workflow name, generated bundle metadata and IPA checks must agree
# in both the Alpha and the Living World update.
run_name = next(line for line in w.splitlines() if line.startswith("run-name: "))
alpha = re.search(r"Dragon Launcher - Build 43 (R[1-9][0-9]*)", run_name)
assert alpha
assert "Dragon Launcher - DLW5" in run_name
assert 'branches: [alpha-v0.3-controls, experiment/dragon-living-world, experiment/dragon-performance]' in w
assert "Dragon Launcher - Performance P1.2" in run_name
expected = f'("P1.2" if performance else "DLW5" if experimental else "{alpha.group(1)}")'
assert f'info["DragonBuildRevision"] = {expected[1:-1]}' in w
assert f'assert info["DragonBuildRevision"] == {expected}' in w
assert 'dragon_id = "org.theuscor.dragonlauncher"' in w
assert 'assert info["CFBundleIdentifier"] == "org.theuscor.dragonlauncher"' in w
assert 'DragonLauncherAccountToken' in w and '@"/DragonLauncher"' in w
assert '"dragonlauncher" if scheme == "amethyst"' in w
assert 'assert info["CFBundleDisplayName"] == "Dragon Launcher"' in w
assert all(old not in w for old in ('dragonlauncher.dlw','DragonLauncherDLW','dragonlauncher-dlw','Dragon Launcher DLW'))
picker=e.split("static DragonBindingPicker *DGMakeLayerPicker",1)[1].split("return picker;",1)[0]
assert "NSMutableArray *manual=[@[" in picker and "] mutableCopy];" in picker
assert "arrayWithObject:" not in picker
assert '@"dragon.layers.inherit"' in picker and '@"dragon.studio.no_action"' in picker
print("Build 43 R4 gameplay hold, extra-slot sequencing, DBC mappings and compact Studio checks passed")
