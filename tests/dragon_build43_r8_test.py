from pathlib import Path
n=Path("Natives/SurfaceViewController+Navigation.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
m=Path("Natives/input/DragonModBindings.m").read_text()
assert "DragonQuickGuideController" not in n and "openAdvancedStudio" not in n
assert "vc.dragonInGameStudio=YES" in n and "nav.modalInPresentation=YES" in n
assert "self.tableView.tableHeaderView=header" in e and "self.headerSave" in e
assert "self.baseline isEqual:[self snapshot]" in e and "BOOL saveCopy=[self dragonShowsLiveBindings]" in e
assert "if(saveCopy)[owner dragonSaveDraft]" in e
assert "dragonCloseQuickGuide{if(self.dragonInGameStudio)[self exitButtonSelector]" in e
assert 'old==0' in m and 'key.keyboard.unknown' in m and '@"unbound":@YES' in m
assert 'unique.intValue!=GLFW_KEY_UNKNOWN?unique:nil' in m
assert 'if([entry[@"unbound"] boolValue])' in e and 'dragon.r8.unbound_hint' in e and 'self.supportsSync&&!manualChoice&&self.pickedEntry' in e
assert 'if([item[@"unbound"] boolValue])continue' in e
print("R8 unified Studio, retained draft safety and no-key discovery checks passed")
