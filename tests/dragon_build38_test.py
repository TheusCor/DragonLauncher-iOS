from pathlib import Path
s=Path("Natives/SurfaceViewController.m").read_text()
c=Path("Natives/input/ControllerInput.m").read_text()
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
g=Path("Natives/SurfaceViewController+Navigation.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
assert "dragonRestoreGamepadCursor" in s and "dragonRestoreGamepadCursor" in c
assert "virtualMouseEnabled=YES" in s
assert "dragon_java_menu_selection" in c and "GLFW_KEY_ENTER" in c
assert "dragon_native_mouse" in n and "self.cursor.userInteractionEnabled=NO" in n
assert "Dragon Gamepad Studio" in g and "LauncherPrefContCfgViewController" in g
assert "DragonXboxDiagram" in e and "applyDBC" in e
assert "if([game[b] intValue]!=0)" in e
assert "NSUUID.UUID.UUIDString" in e
print("Build 38 cursor, guide and preset source checks passed")
