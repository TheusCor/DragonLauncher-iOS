from pathlib import Path
c=Path("Natives/input/ControllerInput.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
m=Path("Natives/input/DragonModBindings.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
assert 'inputContext==1&&layersEnabled' in c
assert "DragonLayerReset(&layerState)" in c and "DragonLayerTarget(&layerState)" in c
assert "DragonLayerRelease(&layerState" in c and "DragonLayerResolve" in c
assert "buttonBindings[code]=@(key)" in c and "int key=binding.intValue" in c
assert "DragonResolveModBinding(catalog,entry" in c and "keys.count==1" in m
assert 'dragonLayersEnabled' in e and 'DGSetLayerEntry' in e and 'DragonLayerSupports' in e
assert 'DGRecognizedAction' in e and 'if(DGLayerMap(self.mapping,layer)[button.stringValue])' in e
assert 'NSUUID.UUID.UUIDString' in e and 'NSDataWritingAtomic' in e
assert 'if(inputContext!=1&&inputContext!=2)return;' in c
assert 'info["CFBundleVersion"] = "43"' in w
assert 'info["DragonBuildRevision"] = "R1"' in w
print("Build 43 opt-in layers, resolved action identity, retained release bindings and non-destructive editor checks passed")
