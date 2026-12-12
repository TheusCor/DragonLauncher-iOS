from pathlib import Path
c=Path("Natives/input/ControllerInput.m").read_text()
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
assert "buttonModifiers[code]=modifiers" in c and "modifiers.reverseObjectEnumerator" in c
assert "DragonLayerModifierValid" in c and "GLFW_MOD_CONTROL" in c
assert "DGFillDBC(self.mapping,self.catalog,YES)" in e and "if([self saveProfile])" in e
assert "DGFillDBC(self.mapping,self.catalog,NO)" in e
assert '@"dragon.dbc.fire",@(SPECIALBTN_MOUSESEC),@[ctrl]' in e
assert '@"dragon.dbc.reduce",@(GLFW_KEY_C),@[ctrl]' in e
assert '@"dragon.dbc.technique",@(SPECIALBTN_MOUSEMID)' in e
assert '@"dragon.dbc.extras",@(GLFW_KEY_E),@[ctrl]' in e
assert 'GLFW_GAMEPAD_BUTTON_X):' in e and '[self catalogKey:@[@"inventory"] fallback:GLFW_KEY_E]' in e
assert 'GLFW_GAMEPAD_BUTTON_Y):[self catalogKey:@[@"fly",@"flight",@"energy control/flight"]' in e
assert 'NSDataWritingAtomic' in e and 'NSUUID.UUID.UUIDString' in e
assert "DragonBuildRevision" in w
print("Build 43 R2 ready DBC preset, compound actions and safe copy checks passed")
