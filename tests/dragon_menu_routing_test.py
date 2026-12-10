from pathlib import Path
c=Path("Natives/input/ControllerInput.m").read_text()
n=Path("Natives/SurfaceViewController+Navigation.m").read_text()
s=Path("Natives/SurfaceViewController.m").read_text()
assert "home.preferredSystemGestureState=GCSystemGestureStateDisabled" in c
assert "claimedHome.preferredSystemGestureState=(GCSystemGestureState)previousHomeGestureState" in c
assert "if(inputContext!=1&&inputContext!=2)return;" in c
assert "if(inputContext==3)" in c and "dragonActivateGamepadMenuSelection" in c
assert "DragonMenuChordCancel(&centerChord)" in c
assert "[ControllerInput reset];\n    self.dragonMenuOpen=open;" in n
assert "[ControllerInput setGameSurfaceVisible:NO];" in s
assert "[ControllerInput suspendHomeCapture];" in s
assert s.count("name:UIApplicationWillResignActiveNotification object:nil]")==1
print("Dragon native menu routing and Home lifecycle source checks passed")

assert "DragonMenuChordObserveInactive(&centerChord,bit,pressed);" in c
assert "if(!pressed)[physicalDown removeObject:@(bit==DragonCenterView?GLFW_GAMEPAD_BUTTON_BACK:GLFW_GAMEPAD_BUTTON_START)]" in c
assert "BOOL returning=inputContext==0&&context!=0;" in c
