from pathlib import Path
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
m=Path("Natives/input/DragonModBindings.m").read_text()
s=Path("Natives/SurfaceViewController.m").read_text()
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
assert "DragonBindingCategory(entry" in e and "return 2;" in m
assert "key_" in m and "options.txt" in m and "writeToFile" not in m
assert "xray" not in m.lower() and "x-ray" not in m.lower()
assert "[self commitEntry:entry manualChoice:path.section!=1]" in e and "self.pickedEntry(choice,manualChoice)" in e
assert "dragonGamepadStepSection:" in e and "dragon.r7.mods" in e
k=s.split("@implementation DragonGamepadKeyboardController",1)[1].split("@end",1)[0]
assert "GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER" in k and "GLFW_KEY_DPAD_UP:GLFW_KEY_DPAD_DOWN" in k
assert "self.commandsOpen=!self.commandsOpen" in k
assert "self.favorites[self.editingFavorite]=self.favoriteDraft.copy" in k
assert "profiles.profilePath" in k and "profiles.selectedProfileName" in k
assert "[self emitKeyboardText:self.favorites[i]]" in k
assert "DNLT,DNRT" in n and "if(shortcuts)" in n
print("R7 category, discovery, favorites and manual history checks passed")

assert "LB:CMD" in k and "dragon.r7.history_hint" in k
assert "/gamemode survival" in k and "/gamemode 0" in k
assert "self.editingFavorite>=0" in k and "if([self.favoriteDraft hasPrefix:" in k
