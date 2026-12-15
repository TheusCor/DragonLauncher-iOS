from pathlib import Path
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
assert "safe.size.width>=650&&safe.size.height>=210" in e
# Check the picker method, not the unrelated Studio header scope.
picker_layout=e.split("- (void)viewDidLayoutSubviews{",1)[1].split("- (void)updatePickerHelp{",1)[0]
assert "CGRect safe=CGRectInset(" in picker_layout
assert "UIEdgeInsets tableInsets=self.tableView.safeAreaInsets" in picker_layout
assert "width-tableInsets.left-tableInsets.right-24" in picker_layout
assert "UIEdgeInsets safe=self.tableView.safeAreaInsets" not in picker_layout
assert "self.modTable.frame" in e and "self.actionTable.frame" in e and "self.assignmentScroll.frame" in e
assert "self.fixedSearch.frame" in e and "self.navigationItem.searchController=search" not in e
assert "self.wideWorkspace.hidden=!wide" in e and "self.tableView.hidden=wide" in e
assert "self.selectedEntry=self.wideActions[path.row]" in e and "confirmWide" in e
assert "manualChoice:[self.selectedEntry" in e and "self.pickedEntry(choice,manualChoice)" in e
assert "DragonBindingCategory(e" in e and "e[@\"modID\"]" in e and "e[@\"modIcon\"]" in e
assert "wideNone" in e and "wideInherit" in e and "renameCurrent" in e
assert "self.previewDiagram.guideSelectedButton=self.targetButton" in e
assert "self.previewDiagram.userInteractionEnabled=NO" in e
assert "dragonGamepadPrefersFocusedScroll" in n
scroll=n.split("- (BOOL)scrollAmount:(CGFloat)amount {",1)[1].split("- (BOOL)stepTabs:",1)[0]
assert "respondsToSelector:@selector(dragonGamepadPrefersFocusedScroll)" in scroll
assert "if(focused)return [self moveScroll:[self directionalScroll]" in scroll
assert "return [self moveScroll:[self primaryScroll]" in scroll
assert "- (BOOL)dragonGamepadPrefersFocusedScroll{return self.wide;}" in e
assert "DGApplyBaseChoice" in e and "dragonSync" in e
print("R12 three-pane picker, fixed search, independent lists and shared assignment source checks passed")
