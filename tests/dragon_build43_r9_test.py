from pathlib import Path
m=Path("Natives/input/DragonModBindings.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
assert "DragonEnrichBindingCatalog" in m and "DragonJarMetadata" in m
assert "mcmod.info" in m and "META-INF/mods.toml" in m and "fabric.mod.json" in m
assert "listFileInfo" in m and "uncompressedSize>limit" in m
assert "CGImageSourceCreateThumbnailAtIndex" in m and "matches.count==1" in m
assert "dispatch_get_global_queue(QOS_CLASS_UTILITY" in e and "DragonEnrichBindingCatalog(snapshot,directory)" in e
assert "self.expandedMod" in e and "toggleFavoriteMod:" in e
assert "DragonBindingCategory(e" in e and "if(entry[@\"group\"])" in e
print("R9 local mod identity, expandable catalog and favorites source checks passed")

controller=Path("Natives/input/ControllerInput.m").read_text()
assert "DragonResolveBindingEntry" in m and "modifierSuffix" in m
assert "DragonResolveBase" in controller and "unavailable=sync" in controller
assert "DragonExplicitNone(baseMetadataMenu[code])" in controller
assert "DGApplyBaseChoice" in e and "dragonSync" in e and "customName" in e

s=Path("Natives/SurfaceViewController.m").read_text()
assert "ASSIGN:OPEN" in s and "ASSIGN:NONE" in s and "GLFW_KEY_ESCAPE" in s
assert "modifierMasks" in s and "if(modifier)CallbackBridge_nativeSendKey(modifier,0,0,0)" in s
assert "refreshBindings" in controller and "!menuHoldButtons.count" in controller

assert "cachedIDs" in m and "bindingIDs containsObject" in m
assert "self.visibleModRows=rows.copy" in e
assert "autoName" in e and "autoName" in controller

assert "rename.frame" in e and "renameCurrent" in e
assert "hasNone" in e and "NONE" in e
