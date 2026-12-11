from pathlib import Path
n=Path("Natives/input/DragonNativeGamepad.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
assert "DragonScrollDelta(rightY,elapsed)" in n and "DragonScrollClamp" in n
assert "moveScroll:[self primaryScroll]" in n
assert "safeAreaLayoutGuide.layoutFrame" in n and "self.focusedPath" in n
assert "[self collect:self.front.view into:items]" in n and "[self collect:scope.view" not in n
assert "indexPathForCell:cell" in n and "validFocus" in n
assert "stepSegment:" in n and "repeatDirection" in n
assert "if(!scrolled&&[self validFocus])" in n
assert "DragonTabShoulderDirection" in n and "dragonGamepadStepSection:" in n
assert "scope==root&&[root isKindOfClass:SurfaceViewController.class]" in n
assert "modal.modalInPresentation" in n and "UIAlertController.class" in n
assert "addTarget:self action:@selector(actionMenuSave)" in e
assert "NSDataWritingAtomic" in e and "NSUUID.UUID.UUIDString" in e
assert 'info["CFBundleVersion"] = "42"' in w
print("Build 42 viewport, primary scroll, reused-cell protection, focus and preserved Studio checks passed")
