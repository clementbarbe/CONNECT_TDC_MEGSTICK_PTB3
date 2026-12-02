"""Check removal of obsolete launcher state and unconditional recovery saving."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
main=(root/'AMEDYST_main.m').read_text()
menu=(root/'src/AMEDYST_GUI.m').read_text()
compact_main=re.sub(r'\s+', '', main)
for obsolete in ('SaveMode','NoSave','EyelinkMode','DisplayWidthMm','pushbutton_SEQ','edit_DeviationSign','edit_LowReward','edit_HighReward','uipanel_Environement'):
    assert obsolete not in main+menu, obsolete
assert "save(S.DataFile,'S')" in compact_main
assert compact_main.index("save(S.DataFile,'S')")<compact_main.index('ADAPT.ExportBehavior(S)')
assert "save(fullfile(S.DataPath,'LastS.mat'),'S')" in compact_main
assert 'popup_TriggerOutput' in menu
assert "'pushbutton_MEG_Run'" in menu
print('PASS: current launcher settings and recovery MAT before derived exports.')
