from pathlib import Path
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
g=Path("Natives/SurfaceViewController+Navigation.m").read_text()
c=Path("Natives/input/ControllerInput.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
p=Path("Natives/LauncherProfilesViewController.m").read_text()
assert "rightThumbstick.yAxis.value" in n and "scrollAmount:" in n
assert "dragonGamepadStepTab:" in n and "dragonGamepadStepSection:" in n
assert "dragonOpenQuickGuide" in c and "dragonGuideBindingForButton:" in g and "dragonMappingForGameplay:" in c
assert "dragonSetTrainingMode:" in g and "if(context==1)trainingMode=NO" in c
assert "if(trainingMode)" in c and "if(inputContext==2)key=DragonMenuKey(controllerKeycode,key)" in c
assert "dragon_gamepad_monitor" in p and "Dragon Input" in g
assert "DragonXboxPhoto" in p and "DragonXboxPhoto" in Path("Natives/input/DragonXboxDiagram.m").read_text()
assert "addTarget:self action:@selector(actionMenuSave)" in e
assert "NSUUID.UUID.UUIDString" in e
print("Build 39 routing, guide, training and Studio source checks passed")
