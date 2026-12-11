from pathlib import Path
p=Path("Natives/LauncherProfilesViewController.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
d=Path("Natives/input/DragonXboxDiagram.m").read_text()
a=Path("scripts/prepare_dragon_artwork.py").read_text()
assert "GCControllerDidConnectNotification" in p and "GCControllerDidDisconnectNotification" in p and "GCController.controllers" in p
assert "UIModalPresentationFullScreen" in p and "layoutStudioHeader" in e and "adjustedContentInset" in e
assert "photoFrame" in d and "photoCenters" in d and "drawInRect:photo" in d
assert "markingsHidden" in d and "toggleDiagramMarkings:" in e and "eye.slash" in e
assert "showArtworkCredits" in e and "Der. Bellemer" in e and "Foto: Der. Bellemer" not in p
assert "trim_xbox_shadow=True" in a
assert 'info["CFBundleVersion"] = "40"' in Path(".github/workflows/dragon-identity.yml").read_text()
print("Build 40 R2 layout, artwork, connection and attribution checks passed")
