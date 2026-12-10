from pathlib import Path
view=Path("Natives/input/DragonGamepadMonitor.m").read_text()
surface=Path("Natives/SurfaceViewController.m").read_text()
assert "self.userInteractionEnabled=NO" in view
assert "pressedChangedHandler =" not in view and "valueChangedHandler =" not in view
assert "CallbackBridge_" not in view and "hideViewFromCapture" not in view
assert "if(!pad){self.hidden=YES;return;}" in view
assert "[weakMonitorOwner dragonTickGamepadMonitor]" in surface
assert "[ControllerInput tick];" in surface
assert "insertSubview:self.dragonGamepadMonitor aboveSubview:self.rootView" in surface
print("Dragon Gamepad monitor source isolation passed")
