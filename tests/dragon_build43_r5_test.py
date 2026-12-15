from pathlib import Path
c=Path("Natives/input/ControllerInput.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
g=Path("Natives/SurfaceViewController+Navigation.m").read_text()
s=Path("Natives/SurfaceViewController.m").read_text()
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
assert "inputContext==2?DragonGamepadMenuGain(x,y):DragonGamepadLookGain(x,y)" in c
assert "@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB):@(GLFW_KEY_LEFT_SHIFT)" in e
assert "dragonPickerForButton:" in e and "dragonSaveDraft" in e
assert "case 4:[self dragonOpenQuickGuide];break;" in g and "case 6:[self dragonOpenQuickGuide];break;" in g
assert "dragonSaveDraft" in e and "dragonShowsLiveBindings" in e and "openAdvancedStudio" not in g
assert "@[@2,@4,@5,@7,@8,@3,@1,@0]" in g and "return 8;" in g
assert "dragonFinishStudio" in e and "hidesBackButton=YES" in e
k=s.split("@implementation DragonGamepadKeyboardController",1)[1].split("@end",1)[0]
assert "CallbackBridge_nativeSendChar" in k and "GLFW_KEY_BACKSPACE" in k and "GLFW_KEY_ENTER" in k
assert "becomeFirstResponder" not in k and "safe.size.height*.37" in k
assert "if(isUseStackQueueCall)CallbackBridge_nativeSendCharMods(ch,0)" in k
assert "self.keyPage=(self.keyPage+1)%3" in k
assert "interactivePopGestureRecognizer.enabled=NO" in g
assert "dragonGamepadForceSelection" in n and "if(forced)mouse=NO;" in n
assert "UIModalPresentationOverFullScreen" in s
print("Build 43 R5 precise Java cursor, held menu Shift, unified guide and native keyboard source checks passed")
