from pathlib import Path
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
m=Path("Natives/input/DragonModBindings.m").read_text()
c=Path("Natives/input/ControllerInput.m").read_text()
assert "dragonGamepadFocusLane:" in e and "lane+step" in n
assert "scrollToRowAtIndexPath:next" in n and "if(d&(d-1))return;" in n
assert "if(!v&&lane==2)" in n and "overlap>4" in n
assert "dragonGamepadPickerHeaderForLane:" in n and ".r13-dbc" in e
assert "UITableViewCellStyleSubtitle reuseIdentifier:@\"wide\"" in e
assert "self.previewHeight.constant" in e and "secondary addArrangedSubview:self.inheritButton" in e
assert "cat==1?@\"__dbc\"" in e and "dbcFamily" in m
assert "bloodline power on" in m and "3rd fn" in m
assert "dragon.r13.flight" in m and "textures/gui/logo.png" in m
assert "if(inputContext==2&&slotMode)gain*=" in c
print("R13 picker lanes, compact layout, DBC grouping and fine cursor source checks passed")
