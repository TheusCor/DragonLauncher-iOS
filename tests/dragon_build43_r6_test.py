from pathlib import Path
c=Path("Natives/input/ControllerInput.m").read_text()
s=Path("Natives/SurfaceViewController.m").read_text()
g=Path("Natives/SurfaceViewController+Navigation.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
assert "key==DragonGamepadSlots" in c and "if(inputContext==2&&slotMode&&DragonSlotDirection" in c
assert "slotMode=NO;slotDirection=-1;slotRepeatAt=0" in c and "dragonSetSlotMode:NO" in c
assert "slotMode&&controllerKeycode==GLFW_GAMEPAD_BUTTON_A" in c
assert "DragonGamepadSlotPitch(windowWidth,windowHeight" in s and "x*self.dragonSlotPitch" in s
assert "hint.userInteractionEnabled=NO" in s
k=s.split("@implementation DragonGamepadKeyboardController",1)[1].split("@end",1)[0]
assert "GLFW_GAMEPAD_BUTTON_LEFT_THUMB" in k and "GLFW_GAMEPAD_BUTTON_X" in k and "GLFW_GAMEPAD_BUTTON_START" in k
assert "GLFW_GAMEPAD_BUTTON_Y" in k and "GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER" in k
assert "safe.size.height*.37" in k and "safe.size.width*.68" in k
assert "dragonGamepadShortcut:focusedView:" in n and "if(shortcuts)" in n
assert "dragon.r6.edit_button" in e and "self.visualCards[code]==view" in e
assert "dragon.r6.quick_actions" in e and "dragon.r6.shift_left" in e and "dragon.r6.shift_right" in e
assert "[self commitEntry:entry manualChoice:path.section!=1]" in e
assert "self.pickedEntry(choice,manualChoice)" in e
assert "manualChoice:[self.selectedEntry" in e
print("Build 43 R6 slot stepping, isolated keyboard shortcuts and direct editing checks passed")
