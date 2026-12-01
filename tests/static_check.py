"""Structural checks supplement the executable MATLAB behavioural tests."""
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'src'
main=(ROOT/'AMEDYST_main.m').read_text()
menu=(SRC/'AMEDYST_GUI.m').read_text()
runner=(SRC/'+ADAPT/Task.m').read_text()
planner=(SRC/'+ADAPT/Planning.m').read_text()
for old in ('pushbutton_MEG_Task1','pushbutton_MEG_Task2','FirstBreakSeconds','MEG.Phase','edit_DeviationSign','edit_LowReward','edit_HighReward'):
    assert old not in main+menu+planner, old
assert 'pushbutton_MEG_Run' in main and 'pushbutton_MEG_Run' in menu
assert 'MEG.CounterbalanceLabels()' in menu
assert not (SRC/'+MEG/RemainingFirstBreak.m').exists()
assert 'MEG.BuildParadigm(' in planner
assert 'ADAPT.MovementStep(' in runner and 'ADAPT.ScoreTrial(' not in runner
assert 'popup_Scoring' not in menu and 'checkbox_ATAPT_display_feedback' not in menu
assert 'Pause : ' not in runner and 'Trop rapide' in runner and 'Trop lent' in runner
recenter=(SRC/'+ADAPT/RecenterJoystick.m').read_text()
assert 'DrawFormattedText' not in recenter
assert 'ADAPT.TrajectoryMetrics(' in runner
assert 'TaskData.Trials' not in main or 'BehaviorSummary' in main
assert 'ADAPT.ExportBehavior(S)' in main
for f in ROOT.rglob('*.m'):
    assert b'\0' not in f.read_bytes(), f
print('PASS: single session launcher, shared planning, measured outcomes, named behavioural exports.')
