from pathlib import Path
n=Path("Natives/LauncherNavigationController.m").read_text()
d=Path("Natives/input/DragonNativeGamepad.m").read_text()
m=Path("Natives/LauncherMenuViewController.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
route=n.split("- (BOOL)dragonGamepadStepTab:",1)[1].split("- (void)dragonNavigateToTab:",1)[0]
assert "viewControllers.count!=1" not in route and "dragonSelectionIndex" not in route
assert "dragonCurrentRootTab" in route and "DragonTabStep" in route
assert "presentedViewController" in route and "dragonDraggingSelection" in route
assert "DragonTabSidebarPage" in n and "openDragonPage:page" in n
assert "self.options[self.lastSelectedIndex].vcArray = contentNavigationController.viewControllers" in m
assert "DragonTabShoulderDirection" in d and "dragonGamepadStepSection:" in d
assert "scope==root&&[root isKindOfClass:SurfaceViewController.class]" in d
assert "if(edge&DNA)" in d and "scrollAmount:" in d
assert '[self scroll:(edge&DNR)?1:-1]' not in d
assert 'info["CFBundleVersion"] = "41"' in w
print("Build 41 actual-root routing, preserved stacks, modal isolation and shoulder-only pages passed")
