from pathlib import Path
touch = Path("Natives/customcontrols/ControlJoystick.m").read_text()
gamepad = Path("Natives/input/ControllerInput.m").read_text()
surface = Path("Natives/SurfaceViewController.m").read_text()
for symbol in ("lastXValue", "lastYValue", "leftShiftHeld"):
    assert symbol not in touch and symbol not in gamepad, symbol
assert "menuCursorAxes" in touch and "menuCursorAxes" not in gamepad
assert "[ControllerInput isShiftHeld]" in touch
assert "[ControlJoystick tickMenuCursor];" in surface
assert "[ControllerInput tick];" in surface
for signature in ("- (void)viewWillDisappear:", "- (void)dragonApplicationWillResign:", "- (void)updateGrabState {"):
    start = surface.index(signature)
    assert "[ControlJoystick resetMenuCursor];" in surface[start:start+250], signature
assert "touchesCancelled:" in touch
print("Dragon touch/gamepad source isolation passed")
