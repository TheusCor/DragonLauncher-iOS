from pathlib import Path
c=Path("Natives/input/ControllerInput.m").read_text()
s=Path("Natives/SurfaceViewController.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
m=Path("Natives/input/DragonModBindings.m").read_text()
assert "menuKeyboardShoulders==DragonLayerBoth" in c and "dragonOpenKeyAssignment" in c
assert "menuKeyboardConsumed|=DragonLayerBoth" in c and "menuKeyboardShoulders=0;menuKeyboardConsumed=0" in c
assert "keyboard.assignmentOpen=assignment" in s and "self.legacyAssignment?0" in s
assert "DGPickerIcon" in e and "UITableViewAutomaticDimension" in e and "NSLineBreakByWordWrapping" in e
assert "self.tableView.bounds.size.width" in e and "self.favoriteFilter" in e
assert "kCGImageSourceThumbnailMaxPixelSize:@144" in m and "bindingIDs containsObject:value" in m
print("R10 capture shortcut, adaptive picker, favorites and legacy catalog source checks passed")
