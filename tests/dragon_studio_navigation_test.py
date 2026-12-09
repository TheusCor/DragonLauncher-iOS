"""Guard against reintroducing duplicate Studio toolbar entries.
This source-level check complements the geometry tests and manual UIKit tests.
"""
from pathlib import Path
import re

source = (Path(__file__).resolve().parents[1] / "Natives/CustomControlsViewController.m").read_text()
selectors = re.findall(r'action:\s*@selector\(([^)]+)\)', source)
for action in (
    "hudAddActions:", "studioAppearanceActions:", "actionMenuBtnEdit",
    "hudUndoAction", "hudRedoAction", "hudPreviewAction:", "hudApplyAction",
    "studioExpandAction", "studioListControls:", "studioGlobalStyleActions:",
    "actionMenuBtnCopy", "studioConfirmRemove:", "studioSmartGroupActions:",
):
    assert selectors.count(action) == 1, (action, selectors.count(action))
for action in ("hudMoreActions:", "hudSelectedActions:", "hudInspectorAction", "hudSnapAction:"):
    assert action not in selectors, action
assert "[self actionMenuAddSubButton]" in source
assert "[self hudExport:sender]" in source
assert "[self studioZoneActions:source]" in source
print("HUD Studio navigation: unique primary entries and retained operations")
