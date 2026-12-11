from pathlib import Path
e=Path("Natives/LauncherPrefContCfgViewController.m").read_text()
n=Path("Natives/LauncherNavigationController.m").read_text()
s=Path("Natives/resources/pt-BR.lproj/Localizable.strings").read_text()
w=Path(".github/workflows/dragon-identity.yml").read_text()
assert "UIBarButtonSystemItemSave" not in e
assert e.count("addTarget:self action:@selector(actionMenuSave)")==1
assert "if(path.row==1)[self offerDBC]" in e and "if(path.row==2){[self showArtworkCredits]" in e
assert "backdrop.userInteractionEnabled=NO" in n
assert '"controller_configurator.section.game_mappings" = "Jogo";' in s
assert '"controller_configurator.section.menu_mappings" = "Menus";' in s
assert 'info["CFBundleVersion"] = "40"' in w and 'info["DragonBuildRevision"] = "R3"' in w
print("Build 40 R3 single save, localized sections and tab backing source checks passed")
