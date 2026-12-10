from pathlib import Path
native=Path("Natives/input/DragonNativeGamepad.m").read_text()
studio=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
mods=Path("Natives/input/DragonModBindings.m").read_text()
scene=Path("Natives/SceneDelegate.m").read_text()
assert "scope==root&&[root isKindOfClass:SurfaceViewController.class]" in native
assert "pressedChangedHandler" not in native and "CallbackBridge" not in native
assert "modal.modalInPresentation" in native and "UIAlertController.class" in native
assert "userInteractionEnabled=NO" in native
assert "[self.dragonNativeGamepad stop]" in scene
assert 'profile[@"defaultGamepadCtrl"]=file' in studio
assert "NSUUID.UUID.UUIDString" in studio and "NSDataWritingAtomic" in studio
assert "DragonReadModBindings()" in studio
assert "options.txt" in mods and "writeToFile" not in mods
assert "DragonLegacyKeyToGLFW" in mods and "key.keyboard." in mods
print("Native navigation and Studio isolation checks passed")

assert "vc.dragonReadOnly=YES" in studio
assert "dragonGamepadBack" in native and "dragonGamepadBack" in studio
assert "control.controller_type" in studio
assert '#import "../utils.h"' in mods
