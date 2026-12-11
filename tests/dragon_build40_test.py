from pathlib import Path
a=Path("scripts/prepare_dragon_artwork.py").read_text()
p=Path("Natives/LauncherProfilesViewController.m").read_text()
g=Path("Natives/SurfaceViewController+Navigation.m").read_text()
m=Path("Natives/input/DragonNavigationMode.h").read_text()
assert 'image_asset("DragonXboxPhoto",cutout,"xbox.png")' in a
assert "DragonGamepadHero" in p and "DefaultProfile" in p and "mappingSummary" in p
assert "DragonSetNavigationSelection" in p and "DragonSetNavigationSelection" in g
assert "control.dragon_java_menu_selection" in m and "control.dragon_native_mouse" in m
assert "dragonOfferPresetOnAppear" in p
assert "DRAGON GUIDE" in g and "HUD Studio" in g
print("Build 40 visual integration source checks passed")
