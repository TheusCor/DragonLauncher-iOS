from pathlib import Path
n=Path("Natives/SurfaceViewController+Navigation.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
c=Path("Natives/input/ControllerInput.m").read_text()
d=Path("Natives/input/DragonXboxDiagram.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
assert "vc.dragonInGameStudio=YES;vc.dragonOpenedInGameplay=gameplay" in n
assert "DragonGuideStepPage" in e and "DragonGuideMakeLayout" in e
assert "dragonGuideBindingForButton:" in e and "resolvedLayers[@(page)][b]" in c
assert 'info[@"modifiers"]=resolvedModifiers' in c and 'info[@"unresolved"]=@YES' in c
assert "if(!gameplay)key=DragonMenuKey" in c and "if(inputContext==2)key=DragonMenuKey" in c
assert "guideActionLabels" in d and "if(self.guideActionLabels)" in d
assert "dragonCloseQuickGuide" in e and "dragonSetTrainingMode:" in e
assert "DragonBuildRevision" in w
print("R3 effective mappings, visual guide and retained training in unified Studio checks passed")
