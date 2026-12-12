from pathlib import Path
n=Path("Natives/SurfaceViewController+Navigation.m").read_text()
c=Path("Natives/input/ControllerInput.m").read_text()
d=Path("Natives/input/DragonXboxDiagram.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
g=n.split("@interface DragonQuickGuideController",1)[1].split("@implementation SurfaceViewController(Navigation)",1)[0]
assert ": UIViewController" in g and "UITableView" not in g and "UIScrollView" not in g
assert "@[@0,@1,@2,@3,@4]" in g and "@[@0,@4]" in g
assert "DragonGuideStepPage" in g and "DragonGuideMakeLayout" in g
assert "dragonGuideBindingForButton:" in g and "resolvedLayers[@(page)][b]" in c
assert 'info[@"modifiers"]=resolvedModifiers' in c and 'info[@"unresolved"]=@YES' in c
assert "if(!gameplay)key=DragonMenuKey" in c and "if(inputContext==2)key=DragonMenuKey" in c
assert "guideActionLabels" in d and "if(self.guideActionLabels)" in d
assert "dragonCloseQuickGuide" in g and "dragonSetTrainingMode:" in g
assert "vc.openedInGameplay=gameplay" in n
assert 'info["DragonBuildRevision"] = "R3"' in w
print("Build 43 R3 read-only effective mappings, compact visual guide and retained training checks passed")
