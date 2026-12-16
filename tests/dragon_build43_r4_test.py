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
# The workflow's advertised revision, generated metadata and IPA check must agree.
revision = re.search(r'^run-name: Dragon Launcher - Build 43 (R[1-9][0-9]*)
picker=e.split("static DragonBindingPicker *DGMakeLayerPicker",1)[1].split("return picker;",1)[0]
assert "NSMutableArray *manual=[@[" in picker and "] mutableCopy];" in picker
assert "arrayWithObject:" not in picker
assert '@"dragon.layers.inherit"' in picker and '@"dragon.studio.no_action"' in picker
print("Build 43 R4 gameplay hold, extra-slot sequencing, DBC mappings and compact Studio checks passed")
, w, re.MULTILINE)
assert revision and int(revision.group(1)[1:]) >= 4
assert re.findall(r'info\["DragonBuildRevision"\] = "(R[1-9][0-9]*)"', w) == [revision.group(1)]
assert re.findall(r'assert info\["DragonBuildRevision"\] == "(R[1-9][0-9]*)"', w) == [revision.group(1)]
picker=e.split("static DragonBindingPicker *DGMakeLayerPicker",1)[1].split("return picker;",1)[0]
assert "NSMutableArray *manual=[@[" in picker and "] mutableCopy];" in picker
assert "arrayWithObject:" not in picker
assert '@"dragon.layers.inherit"' in picker and '@"dragon.studio.no_action"' in picker
print("Build 43 R4 gameplay hold, extra-slot sequencing, DBC mappings and compact Studio checks passed")
